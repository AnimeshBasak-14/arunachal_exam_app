-- Migration: 012_no_repeat_selection.sql
-- Description: No-repeat question selection RPC (next_items) with 14-day cluster exclusion,
--              session deduplication, multi-factor scoring, per-user daily pseudo-random
--              jitter sampling, and atomic batch-shown state recording.
-- Reversible: Yes (see 012_no_repeat_selection.down.sql)

BEGIN;

-- 1. Ensure sessions tracks shown items in this session
ALTER TABLE public.sessions
    ADD COLUMN IF NOT EXISTS shown_item_ids uuid[] DEFAULT '{}';

-- 2. Function: next_items ----------------------------------------------------
CREATE OR REPLACE FUNCTION public.next_items(
    p_mode text DEFAULT 'adaptive_practice',
    p_topic text DEFAULT NULL,
    p_n integer DEFAULT 10,
    p_session_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid;
    v_session_shown uuid[] := '{}';
    v_chosen_items jsonb;
    v_chosen_ids uuid[];
BEGIN
    -- 1. Identify user from JWT or session setting
    v_user_id := coalesce(auth.uid(), nullif(current_setting('request.jwt.claim.sub', true), '')::uuid);
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required to fetch practice items';
    END IF;

    -- Serialize concurrent requests for the same user
    PERFORM pg_advisory_xact_lock(hashtext(v_user_id::text));

    -- 2. Fetch already shown items for this session (if session provided)
    IF p_session_id IS NOT NULL THEN
        SELECT coalesce(shown_item_ids, '{}')
        INTO v_session_shown
        FROM public.sessions
        WHERE id = p_session_id AND user_id = v_user_id
        FOR UPDATE;
    END IF;

    -- 3. Select candidates with 14-day cluster exclusion and multi-factor scoring
    WITH recent_clusters AS (
        -- Clusters seen in the last 14 days
        SELECT DISTINCT i2.cluster_id
        FROM public.user_item_state uis
        JOIN public.items i2 ON i2.id = uis.item_id
        WHERE uis.user_id = v_user_id
          AND uis.last_seen >= (now() - interval '14 days')
        UNION
        SELECT DISTINCT i3.cluster_id
        FROM public.attempts att
        JOIN public.items i3 ON i3.id = att.item_id
        WHERE att.user_id = v_user_id
          AND (att.answered_at >= (now() - interval '14 days') OR att.shown_at >= (now() - interval '14 days'))
    ),
    candidates AS (
        SELECT 
            i.id,
            i.cluster_id,
            i.kind,
            i.topic,
            i.subtopic,
            coalesce(q.question_text, '') AS question_text,
            coalesce(q.options, '[]'::jsonb) AS options,
            q.question_image_url,
            q.difficulty,
            q.content_format,
            q.question_type,
            q.direction_text,
            -- Multi-factor score: need(topic) + due(item) - flag_rate + daily per-user jitter
            (
                -- w1: need (inversely proportional to topic mastery mu)
                0.40 * coalesce(1.0 - (utm.mu / 50.0), 0.50)
                -- w2: spaced-repetition due bonus
                + 0.30 * CASE 
                    WHEN p_mode = 'review' AND uis.due_at <= now() THEN 1.0
                    WHEN uis.item_id IS NULL THEN 0.60 -- fresh item bonus
                    WHEN uis.due_at <= now() THEN 0.80
                    ELSE 0.10
                END
                -- -w6: penalty for flagged items
                - 0.50 * coalesce(ist.flag_rate, 0.0)
                -- Pseudo-random deterministic jitter per (user, day, item, session)
                + 0.35 * (
                    mod(
                        abs(('x' || substr(md5(v_user_id::text || current_date::text || i.id::text || coalesce(p_session_id::text, '')), 1, 8))::bit(32)::bigint),
                        1000
                    )::double precision / 1000.0
                )
            ) AS score
        FROM public.items i
        LEFT JOIN public.questions q ON (i.source = 'questions' AND i.source_id = q.id::text)
        LEFT JOIN public.user_item_state uis ON (uis.user_id = v_user_id AND uis.item_id = i.id)
        LEFT JOIN public.user_topic_mastery utm ON (utm.user_id = v_user_id AND utm.topic = i.topic)
        LEFT JOIN public.item_stats ist ON (ist.item_id = i.id)
        WHERE i.status = 'live'
          AND (p_topic IS NULL OR btrim(p_topic) = '' OR lower(i.topic) = lower(btrim(p_topic)))
          -- 14-day cluster exclusion
          AND i.cluster_id NOT IN (SELECT cluster_id FROM recent_clusters)
          -- Session deduplication
          AND (p_session_id IS NULL OR NOT (i.id = ANY(v_session_shown)))
    ),
    deduped_by_cluster AS (
        -- Allow at most one item per cluster per batch
        SELECT 
            c.*,
            ROW_NUMBER() OVER (PARTITION BY c.cluster_id ORDER BY c.score DESC) as cluster_rank
        FROM candidates c
    ),
    selected AS (
        SELECT 
            d.id,
            d.kind,
            d.topic,
            d.subtopic,
            d.question_text,
            d.options,
            d.question_image_url,
            d.difficulty,
            d.content_format,
            d.question_type,
            d.direction_text
        FROM deduped_by_cluster d
        WHERE d.cluster_rank = 1
        ORDER BY d.score DESC
        LIMIT greatest(1, coalesce(p_n, 10))
    )
    SELECT 
        coalesce(
            jsonb_agg(
                jsonb_build_object(
                    'item_id', s.id,
                    'kind', s.kind,
                    'topic', s.topic,
                    'subtopic', s.subtopic,
                    'question_text', s.question_text,
                    'options', s.options,
                    'question_image_url', s.question_image_url,
                    'difficulty', s.difficulty,
                    'content_format', s.content_format,
                    'question_type', s.question_type,
                    'direction_text', s.direction_text
                )
            ),
            '[]'::jsonb
        ),
        array_agg(s.id)
    INTO v_chosen_items, v_chosen_ids
    FROM selected s;

    -- 4. If no items found, return empty array immediately
    IF v_chosen_ids IS NULL OR array_length(v_chosen_ids, 1) IS NULL THEN
        RETURN '[]'::jsonb;
    END IF;

    -- 5. Record the batch as shown in the same transaction
    -- 5.1 Update or insert user_item_state with last_seen = now()
    INSERT INTO public.user_item_state (
        user_id, item_id, seen_count, last_seen, ease, interval_days, due_at, lapses
    )
    SELECT 
        v_user_id,
        unnest(v_chosen_ids),
        0,
        now(),
        2.5,
        1,
        now(),
        0
    ON CONFLICT (user_id, item_id) DO UPDATE SET
        last_seen = now();

    -- 5.2 Append to session shown_item_ids if session given
    IF p_session_id IS NOT NULL THEN
        UPDATE public.sessions
        SET shown_item_ids = array_cat(coalesce(shown_item_ids, '{}'), v_chosen_ids)
        WHERE id = p_session_id AND user_id = v_user_id;
    END IF;

    -- 6. Return items without answer keys
    RETURN v_chosen_items;
END;
$$;

-- Security & Permissions
REVOKE ALL ON FUNCTION public.next_items(text, text, integer, uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.next_items(text, text, integer, uuid) TO authenticated;

COMMIT;

