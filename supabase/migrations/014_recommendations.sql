-- Migration: 014_recommendations.sql
-- Description: Recommendation engine foundation:
--              1. rec_weights table for live tuning without code deploys.
--              2. apply_mastery_decay function for Bayesian time decay.
--              3. get_focus(user) RPC returning the weakest 3 topics with human-readable reasons.
--              4. next_items dynamic scoring integration using rec_weights.
-- Reversible: Yes (see 014_recommendations.down.sql)

BEGIN;

-- 1. Table: rec_weights ------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.rec_weights (
    key         text PRIMARY KEY,
    weight      double precision NOT NULL,
    description text,
    updated_at  timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.rec_weights ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone authenticated can read rec_weights" ON public.rec_weights;
CREATE POLICY "Anyone authenticated can read rec_weights"
    ON public.rec_weights FOR SELECT TO authenticated
    USING (true);

DROP POLICY IF EXISTS "Admins manage rec_weights" ON public.rec_weights;
CREATE POLICY "Admins manage rec_weights"
    ON public.rec_weights FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

REVOKE ALL ON public.rec_weights FROM anon;
GRANT SELECT ON public.rec_weights TO authenticated;

-- Seed default recommendation weights
INSERT INTO public.rec_weights (key, weight, description) VALUES
    ('w_need', 0.40, 'Weight for learner topic mastery need (low mastery / high uncertainty)'),
    ('w_due', 0.30, 'Weight for spaced-repetition due bonus (overdue items first)'),
    ('w_fit', 0.20, 'Weight for matching question difficulty to learner ability (~70% success)'),
    ('w_exam', 0.20, 'Weight for historical exam frequency and syllabus importance'),
    ('w_recency', 0.50, 'Penalty weight for recently seen clusters'),
    ('w_flag_penalty', 0.50, 'Penalty weight for suspect or flagged items'),
    ('w_explore', 0.35, 'Exploration share for untouched high-yield syllabus topics')
ON CONFLICT (key) DO UPDATE SET
    weight = EXCLUDED.weight,
    description = EXCLUDED.description,
    updated_at = now();

-- 2. Function: apply_mastery_decay -------------------------------------------
-- Decays topic mastery mu toward baseline (20.0) and increases uncertainty sigma
-- as time elapses without practice.
CREATE OR REPLACE FUNCTION public.apply_mastery_decay(
    p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE public.user_topic_mastery
    SET 
        mu = round((
            20.0 + (mu - 20.0) * exp(-0.03 * (extract(epoch from (now() - updated_at)) / 86400.0))
        )::numeric, 2),
        sigma = round((
            least(8.33, sqrt(sigma * sigma + 0.15 * (extract(epoch from (now() - updated_at)) / 86400.0)))
        )::numeric, 2),
        updated_at = now()
    WHERE user_id = p_user_id
      AND updated_at < (now() - interval '1 day');
END;
$$;

REVOKE ALL ON FUNCTION public.apply_mastery_decay(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.apply_mastery_decay(uuid) TO authenticated;

-- 3. Function: get_focus -----------------------------------------------------
-- Returns the weakest 3 topics for a learner with an explainable one-line reason.
CREATE OR REPLACE FUNCTION public.get_focus(
    p_user_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid;
    v_result jsonb;
BEGIN
    v_user_id := coalesce(p_user_id, auth.uid(), nullif(current_setting('request.jwt.claim.sub', true), '')::uuid);
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required to retrieve focus recommendations';
    END IF;

    -- Apply stale topic decay before computing recommendations
    PERFORM public.apply_mastery_decay(v_user_id);

    WITH live_topics AS (
        SELECT topic, count(*) as live_questions
        FROM public.items
        WHERE status = 'live'
        GROUP BY topic
    ),
    topic_data AS (
        SELECT 
            lt.topic,
            lt.live_questions,
            coalesce(utm.mu, 25.0) as mu,
            coalesce(utm.sigma, 8.33) as sigma,
            coalesce(utm.answered, 0) as answered,
            coalesce(utm.correct, 0) as correct,
            coalesce(extract(day from (now() - utm.updated_at))::int, 99) as days_stale
        FROM live_topics lt
        LEFT JOIN public.user_topic_mastery utm 
            ON (utm.user_id = v_user_id AND utm.topic = lt.topic)
    ),
    scored_topics AS (
        SELECT 
            td.topic,
            td.mu,
            td.sigma,
            td.answered,
            td.correct,
            CASE 
                WHEN td.answered > 0 THEN round((td.correct::numeric / td.answered)::numeric, 2)
                ELSE 0.00
            END as accuracy,
            td.days_stale,
            -- Human-readable explainable reason
            CASE 
                WHEN td.answered = 0 THEN 
                    'Untouched syllabus topic — practice to establish your baseline mastery.'
                WHEN td.answered >= 3 AND (td.correct::float / td.answered) < 0.40 THEN 
                    'Low accuracy (' || round((td.correct::float / td.answered * 100)::numeric)::text || '% across ' || td.answered::text || ' questions) — needs immediate drill.'
                WHEN td.answered >= 3 AND (td.correct::float / td.answered) < 0.65 THEN 
                    'Moderate accuracy (' || round((td.correct::float / td.answered * 100)::numeric)::text || '%) — practice needed for competitive exam readiness.'
                WHEN td.days_stale >= 7 THEN 
                    'Not practiced in ' || td.days_stale::text || ' days — review now to prevent memory decay.'
                ELSE 
                    'Mastery score is ' || round(td.mu::numeric, 1)::text || '/50 — targeted refinement recommended.'
            END as reason,
            -- Calibrated urgency ranking score
            (
                CASE 
                    WHEN td.answered > 0 THEN 
                        (50.0 - td.mu) * 2.5 + (1.0 - (td.correct::float / td.answered)) * 40.0 + least(20.0, td.days_stale * 1.5)
                    ELSE 
                        55.0 + least(25.0, td.live_questions * 0.8)
                END
            ) as urgency
        FROM topic_data td
    ),
    top_focus AS (
        SELECT 
            st.topic,
            round(st.mu::numeric, 1) as mastery_score,
            round(st.accuracy::numeric, 2) as accuracy,
            st.answered,
            st.correct,
            st.reason
        FROM scored_topics st
        ORDER BY st.urgency DESC, st.topic ASC
        LIMIT 3
    )
    SELECT coalesce(
        jsonb_agg(
            jsonb_build_object(
                'topic', tf.topic,
                'mastery_score', tf.mastery_score,
                'accuracy', tf.accuracy,
                'answered_count', tf.answered,
                'correct_count', tf.correct,
                'reason', tf.reason
            )
        ),
        '[]'::jsonb
    )
    INTO v_result
    FROM top_focus tf;

    RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.get_focus(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_focus(uuid) TO authenticated;

-- 4. Update next_items to dynamically read rec_weights -----------------------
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
    v_w_need double precision;
    v_w_due double precision;
    v_w_flag double precision;
    v_w_explore double precision;
BEGIN
    v_user_id := coalesce(auth.uid(), nullif(current_setting('request.jwt.claim.sub', true), '')::uuid);
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required to fetch practice items';
    END IF;

    PERFORM pg_advisory_xact_lock(hashtext(v_user_id::text));

    -- Read live weights from rec_weights table
    SELECT 
        coalesce((SELECT weight FROM public.rec_weights WHERE key = 'w_need'), 0.40),
        coalesce((SELECT weight FROM public.rec_weights WHERE key = 'w_due'), 0.30),
        coalesce((SELECT weight FROM public.rec_weights WHERE key = 'w_flag_penalty'), 0.50),
        coalesce((SELECT weight FROM public.rec_weights WHERE key = 'w_explore'), 0.35)
    INTO v_w_need, v_w_due, v_w_flag, v_w_explore;

    IF p_session_id IS NOT NULL THEN
        SELECT coalesce(shown_item_ids, '{}')
        INTO v_session_shown
        FROM public.sessions
        WHERE id = p_session_id AND user_id = v_user_id
        FOR UPDATE;
    END IF;

    WITH recent_clusters AS (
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
            (
                v_w_need * coalesce(1.0 - (utm.mu / 50.0), 0.50)
                + v_w_due * CASE 
                    WHEN p_mode = 'review' AND uis.due_at <= now() THEN 1.0
                    WHEN uis.item_id IS NULL THEN 0.60
                    WHEN uis.due_at <= now() THEN 0.80
                    ELSE 0.10
                END
                - v_w_flag * coalesce(ist.flag_rate, 0.0)
                + v_w_explore * (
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
          AND i.cluster_id NOT IN (SELECT cluster_id FROM recent_clusters)
          AND (p_session_id IS NULL OR NOT (i.id = ANY(v_session_shown)))
    ),
    deduped_by_cluster AS (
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

    IF v_chosen_ids IS NULL OR array_length(v_chosen_ids, 1) IS NULL THEN
        RETURN '[]'::jsonb;
    END IF;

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

    IF p_session_id IS NOT NULL THEN
        UPDATE public.sessions
        SET shown_item_ids = array_cat(coalesce(shown_item_ids, '{}'), v_chosen_ids)
        WHERE id = p_session_id AND user_id = v_user_id;
    END IF;

    RETURN v_chosen_items;
END;
$$;

COMMIT;

