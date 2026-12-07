-- Migration: 015_nightly_quality_loop.sql
-- Description: Nightly quality loop:
--              1. Expands items.status CHECK constraint to include 'needs_review'.
--              2. Creates item_review_queue table for admin inspection.
--              3. Creates run_quality_loop RPC that recomputes psychometric item_stats
--                 (difficulty, discrimination, flag_rate, most_chosen mode) and moves
--                 anomalous questions (miss rate >95%/<5%, negative discrimination,
--                 probable wrong key, high flag rate) to 'needs_review'.
-- Reversible: Yes (see 015_nightly_quality_loop.down.sql)

BEGIN;

-- 1. Modify items status constraint to allow 'needs_review' -------------------
ALTER TABLE public.items DROP CONSTRAINT IF EXISTS items_status_check;
ALTER TABLE public.items ADD CONSTRAINT items_status_check 
    CHECK (status IN ('draft', 'live', 'needs_review', 'retired'));

-- 2. Table: item_review_queue ------------------------------------------------
CREATE TABLE IF NOT EXISTS public.item_review_queue (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    item_id           uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
    issue_type        text NOT NULL CHECK (issue_type IN ('extreme_miss_rate', 'negative_discrimination', 'probable_wrong_key', 'high_flag_rate', 'ocr_error')),
    severity          text NOT NULL DEFAULT 'medium' CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    details           jsonb NOT NULL DEFAULT '{}'::jsonb,
    status            text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'resolved', 'dismissed')),
    resolved_by       text,
    resolved_at       timestamptz,
    created_at        timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT item_review_queue_item_issue_uniq UNIQUE (item_id, issue_type)
);

ALTER TABLE public.item_review_queue ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins manage item_review_queue" ON public.item_review_queue;
CREATE POLICY "Admins manage item_review_queue"
    ON public.item_review_queue FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

REVOKE ALL ON public.item_review_queue FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.item_review_queue TO authenticated;

-- 3. Function: run_quality_loop ----------------------------------------------
CREATE OR REPLACE FUNCTION public.run_quality_loop()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_items_recomputed integer := 0;
    v_items_moved_to_review integer := 0;
    v_wrong_keys_flagged integer := 0;
    v_extreme_miss_flagged integer := 0;
    v_neg_discrim_flagged integer := 0;
    v_high_flags_flagged integer := 0;
BEGIN
    -- 1. Recompute item_stats from attempts & question_flags
    WITH attempt_aggregates AS (
        SELECT 
            a.item_id,
            count(*) as shown_count,
            count(CASE WHEN a.correct = true THEN 1 END) as correct_count,
            round(coalesce(avg(NULLIF(a.ms_taken, 0)), 0))::int as avg_ms
        FROM public.attempts a
        GROUP BY a.item_id
    ),
    learner_ranks AS (
        SELECT 
            a.item_id,
            a.user_id,
            a.correct,
            coalesce(utm.mu, 25.0) as learner_mu,
            PERCENT_RANK() OVER (PARTITION BY a.item_id ORDER BY coalesce(utm.mu, 25.0)) as pct_rank
        FROM public.attempts a
        JOIN public.items i ON i.id = a.item_id
        LEFT JOIN public.user_topic_mastery utm ON (utm.user_id = a.user_id AND utm.topic = i.topic)
        WHERE a.correct IS NOT NULL
    ),
    cohort_stats AS (
        SELECT 
            lr.item_id,
            coalesce(avg(CASE WHEN lr.pct_rank >= 0.65 THEN CASE WHEN lr.correct THEN 1.0 ELSE 0.0 END END), 0.5) as p_upper,
            coalesce(avg(CASE WHEN lr.pct_rank <= 0.35 THEN CASE WHEN lr.correct THEN 1.0 ELSE 0.0 END END), 0.5) as p_lower
        FROM learner_ranks lr
        GROUP BY lr.item_id
    ),
    flag_stats AS (
        SELECT 
            i.id as item_id,
            count(qf.id) as flags_count
        FROM public.items i
        JOIN public.question_flags qf ON (i.source = 'questions' AND i.source_id = qf.question_id::text)
        WHERE qf.resolved IS NOT TRUE
        GROUP BY i.id
    )
    UPDATE public.item_stats s
    SET 
        shown = agg.shown_count,
        correct = agg.correct_count,
        avg_ms = agg.avg_ms,
        difficulty = round((1.0 - (agg.correct_count::float / agg.shown_count))::numeric, 4),
        discrimination = CASE 
            WHEN agg.shown_count >= 15 THEN round((coalesce(cs.p_upper, 0.5) - coalesce(cs.p_lower, 0.5))::numeric, 4)
            ELSE 0.0000
        END,
        flag_rate = round((coalesce(fs.flags_count, 0)::float / agg.shown_count)::numeric, 4),
        updated_at = now()
    FROM attempt_aggregates agg
    LEFT JOIN cohort_stats cs ON cs.item_id = agg.item_id
    LEFT JOIN flag_stats fs ON fs.item_id = agg.item_id
    WHERE s.item_id = agg.item_id;

    GET DIAGNOSTICS v_items_recomputed = ROW_COUNT;

    -- 2. Detect anomalies and populate item_review_queue

    -- 2.1 Anomaly: Extreme miss rate (>95% or <5% with 50+ answers)
    WITH extreme_miss AS (
        SELECT 
            s.item_id,
            s.shown,
            s.difficulty,
            s.correct
        FROM public.item_stats s
        JOIN public.items i ON i.id = s.item_id
        WHERE i.status = 'live'
          AND s.shown >= 50
          AND (s.difficulty > 0.95 OR s.difficulty < 0.05)
    )
    INSERT INTO public.item_review_queue (item_id, issue_type, severity, details)
    SELECT 
        em.item_id,
        'extreme_miss_rate',
        CASE WHEN em.difficulty > 0.95 THEN 'high' ELSE 'low' END,
        jsonb_build_object(
            'shown', em.shown,
            'difficulty', em.difficulty,
            'correct', em.correct,
            'miss_rate_pct', round((em.difficulty * 100)::numeric, 1),
            'detected_at', now()
        )
    FROM extreme_miss em
    ON CONFLICT (item_id, issue_type) DO UPDATE SET
        details = EXCLUDED.details,
        severity = EXCLUDED.severity;

    GET DIAGNOSTICS v_extreme_miss_flagged = ROW_COUNT;

    -- 2.2 Anomaly: Negative discrimination (strong learners miss more than weak learners)
    WITH neg_discrim AS (
        SELECT 
            s.item_id,
            s.shown,
            s.discrimination,
            s.difficulty
        FROM public.item_stats s
        JOIN public.items i ON i.id = s.item_id
        WHERE i.status = 'live'
          AND s.shown >= 20
          AND s.discrimination < -0.05
    )
    INSERT INTO public.item_review_queue (item_id, issue_type, severity, details)
    SELECT 
        nd.item_id,
        'negative_discrimination',
        'high',
        jsonb_build_object(
            'shown', nd.shown,
            'discrimination', nd.discrimination,
            'difficulty', nd.difficulty,
            'detected_at', now()
        )
    FROM neg_discrim nd
    ON CONFLICT (item_id, issue_type) DO UPDATE SET
        details = EXCLUDED.details,
        severity = EXCLUDED.severity;

    GET DIAGNOSTICS v_neg_discrim_flagged = ROW_COUNT;

    -- 2.3 Anomaly: Probable wrong key (most-chosen answer differs from official key)
    WITH choice_modes AS (
        SELECT 
            a.item_id,
            lower(btrim(a.chosen)) as chosen_option,
            count(*) as choice_count,
            ROW_NUMBER() OVER (PARTITION BY a.item_id ORDER BY count(*) DESC) as rk
        FROM public.attempts a
        WHERE a.chosen IS NOT NULL AND btrim(a.chosen) <> ''
        GROUP BY a.item_id, lower(btrim(a.chosen))
    ),
    wrong_key_candidates AS (
        SELECT 
            cm.item_id,
            cm.chosen_option as most_chosen,
            cm.choice_count as most_chosen_count,
            s.shown,
            coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), '')) as official_key
        FROM choice_modes cm
        JOIN public.item_stats s ON s.item_id = cm.item_id
        JOIN public.items i ON i.id = cm.item_id
        LEFT JOIN public.questions q ON (i.source = 'questions' AND i.source_id = q.id::text)
        WHERE cm.rk = 1
          AND i.status = 'live'
          AND s.shown >= 20
          AND (cm.choice_count::float / s.shown) >= 0.50
          AND lower(cm.chosen_option) <> lower(coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), ''), ''))
    )
    INSERT INTO public.item_review_queue (item_id, issue_type, severity, details)
    SELECT 
        wk.item_id,
        'probable_wrong_key',
        'critical',
        jsonb_build_object(
            'shown', wk.shown,
            'most_chosen', wk.most_chosen,
            'most_chosen_share', round((wk.most_chosen_count::float / wk.shown * 100)::numeric, 1),
            'official_key', wk.official_key,
            'detected_at', now()
        )
    FROM wrong_key_candidates wk
    ON CONFLICT (item_id, issue_type) DO UPDATE SET
        details = EXCLUDED.details,
        severity = EXCLUDED.severity;

    GET DIAGNOSTICS v_wrong_keys_flagged = ROW_COUNT;

    -- 2.4 Anomaly: High flag rate (> 15% of attempts flagged)
    WITH high_flags AS (
        SELECT 
            s.item_id,
            s.shown,
            s.flag_rate
        FROM public.item_stats s
        JOIN public.items i ON i.id = s.item_id
        WHERE i.status = 'live'
          AND s.shown >= 10
          AND s.flag_rate >= 0.15
    )
    INSERT INTO public.item_review_queue (item_id, issue_type, severity, details)
    SELECT 
        hf.item_id,
        'high_flag_rate',
        'high',
        jsonb_build_object(
            'shown', hf.shown,
            'flag_rate', hf.flag_rate,
            'flag_rate_pct', round((hf.flag_rate * 100)::numeric, 1),
            'detected_at', now()
        )
    FROM high_flags hf
    ON CONFLICT (item_id, issue_type) DO UPDATE SET
        details = EXCLUDED.details,
        severity = EXCLUDED.severity;

    GET DIAGNOSTICS v_high_flags_flagged = ROW_COUNT;

    -- 3. Move flagged items from 'live' to 'needs_review'
    UPDATE public.items
    SET status = 'needs_review'
    WHERE id IN (
        SELECT DISTINCT item_id 
        FROM public.item_review_queue 
        WHERE status = 'pending'
    )
    AND status = 'live';

    GET DIAGNOSTICS v_items_moved_to_review = ROW_COUNT;

    RETURN jsonb_build_object(
        'items_recomputed', v_items_recomputed,
        'items_moved_to_needs_review', v_items_moved_to_review,
        'extreme_miss_rate_flagged', v_extreme_miss_flagged,
        'negative_discrimination_flagged', v_neg_discrim_flagged,
        'probable_wrong_keys_flagged', v_wrong_keys_flagged,
        'high_flag_rate_flagged', v_high_flags_flagged,
        'executed_at', now()
    );
END;
$$;

REVOKE ALL ON FUNCTION public.run_quality_loop() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.run_quality_loop() TO authenticated;

COMMIT;
