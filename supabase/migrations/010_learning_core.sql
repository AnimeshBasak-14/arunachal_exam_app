-- Migration: 010_learning_core.sql
-- Description: Foundation schema for Dawnlit learning core (items, sessions, attempts,
--              user_item_state, user_topic_mastery, item_stats), indexes, RLS, and backfill.
-- Reversible: Yes (see 010_learning_core.down.sql)

BEGIN;

-- 0. Required Extensions -----------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- 1. Table: items ------------------------------------------------------------
-- Canonical askable entity (MCQ bank item, learn card, flip card).
CREATE TABLE IF NOT EXISTS public.items (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind         text NOT NULL CHECK (kind IN ('mcq_bank', 'card_quiz', 'card_flip')),
    source       text NOT NULL,
    source_id    text NOT NULL,
    topic        text NOT NULL DEFAULT 'General',
    subtopic     text,
    status       text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'live', 'retired')),
    version      integer NOT NULL DEFAULT 1,
    content_hash text NOT NULL,
    cluster_id   uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at   timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT items_source_source_id_uniq UNIQUE (source, source_id)
);

-- 2. Table: sessions ---------------------------------------------------------
-- Study or test session (mock, adaptive practice, spaced review).
CREATE TABLE IF NOT EXISTS public.sessions (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    mode        text NOT NULL,
    started_at  timestamptz NOT NULL DEFAULT now(),
    finished_at timestamptz,
    seed        integer
);

-- 3. Table: attempts ---------------------------------------------------------
-- Append-only event log of every answered question. Rebuilds all derived state.
CREATE TABLE IF NOT EXISTS public.attempts (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    item_id     uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
    session_id  uuid REFERENCES public.sessions(id) ON DELETE SET NULL,
    chosen      text,
    correct     boolean,
    ms_taken    integer,
    shown_at    timestamptz,
    answered_at timestamptz NOT NULL DEFAULT now(),
    client_id   uuid NOT NULL,
    CONSTRAINT attempts_user_client_uniq UNIQUE (user_id, client_id)
);

-- 4. Table: user_item_state --------------------------------------------------
-- Spaced-repetition scheduling state (SuperMemo SM-2 parameters per user & item).
CREATE TABLE IF NOT EXISTS public.user_item_state (
    user_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    item_id       uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
    seen_count    integer NOT NULL DEFAULT 0,
    last_seen     timestamptz NOT NULL DEFAULT now(),
    ease          double precision NOT NULL DEFAULT 2.5,
    interval_days integer NOT NULL DEFAULT 1,
    due_at        timestamptz NOT NULL DEFAULT now(),
    lapses        integer NOT NULL DEFAULT 0,
    PRIMARY KEY (user_id, item_id)
);

-- 5. Table: user_topic_mastery -----------------------------------------------
-- Bayesian / TrueSkill learner model per topic (mean mu, uncertainty sigma).
CREATE TABLE IF NOT EXISTS public.user_topic_mastery (
    user_id    uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    topic      text NOT NULL,
    mu         double precision NOT NULL DEFAULT 25.0,
    sigma      double precision NOT NULL DEFAULT 8.33,
    answered   integer NOT NULL DEFAULT 0,
    correct    integer NOT NULL DEFAULT 0,
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, topic)
);

-- 6. Table: item_stats -------------------------------------------------------
-- Crowd-sourced telemetry and Psychometric Item Response Theory (IRT) metrics.
CREATE TABLE IF NOT EXISTS public.item_stats (
    item_id        uuid PRIMARY KEY REFERENCES public.items(id) ON DELETE CASCADE,
    shown          integer NOT NULL DEFAULT 0,
    correct        integer NOT NULL DEFAULT 0,
    avg_ms         integer NOT NULL DEFAULT 0,
    difficulty     double precision NOT NULL DEFAULT 0.5,
    discrimination double precision NOT NULL DEFAULT 0.0,
    flag_rate      double precision NOT NULL DEFAULT 0.0,
    updated_at     timestamptz NOT NULL DEFAULT now()
);

-- 7. Indexes -----------------------------------------------------------------
CREATE INDEX IF NOT EXISTS attempts_user_answered_idx ON public.attempts(user_id, answered_at DESC);
CREATE INDEX IF NOT EXISTS attempts_item_idx ON public.attempts(item_id);
CREATE INDEX IF NOT EXISTS user_item_state_user_due_idx ON public.user_item_state(user_id, due_at);
CREATE INDEX IF NOT EXISTS items_topic_status_idx ON public.items(topic, status);
CREATE INDEX IF NOT EXISTS items_cluster_id_idx ON public.items(cluster_id);
CREATE INDEX IF NOT EXISTS items_content_hash_idx ON public.items(content_hash);
CREATE INDEX IF NOT EXISTS items_status_idx ON public.items(status);
CREATE INDEX IF NOT EXISTS sessions_user_started_idx ON public.sessions(user_id, started_at DESC);

-- 8. Row Level Security (RLS) ------------------------------------------------
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_item_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_topic_mastery ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.item_stats ENABLE ROW LEVEL SECURITY;

-- 8.1 items policies
DROP POLICY IF EXISTS "Anyone authenticated can read live items" ON public.items;
CREATE POLICY "Anyone authenticated can read live items"
    ON public.items FOR SELECT TO authenticated
    USING (status = 'live' OR public.is_admin());

DROP POLICY IF EXISTS "Admins manage items" ON public.items;
CREATE POLICY "Admins manage items"
    ON public.items FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 8.2 sessions policies
DROP POLICY IF EXISTS "Users read own sessions" ON public.sessions;
CREATE POLICY "Users read own sessions"
    ON public.sessions FOR SELECT TO authenticated
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users insert own sessions" ON public.sessions;
CREATE POLICY "Users insert own sessions"
    ON public.sessions FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users update own sessions" ON public.sessions;
CREATE POLICY "Users update own sessions"
    ON public.sessions FOR UPDATE TO authenticated
    USING (auth.uid() = user_id OR public.is_admin())
    WITH CHECK (auth.uid() = user_id OR public.is_admin());

-- 8.3 attempts policies (append-only)
DROP POLICY IF EXISTS "Users read own attempts" ON public.attempts;
CREATE POLICY "Users read own attempts"
    ON public.attempts FOR SELECT TO authenticated
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users insert own attempts" ON public.attempts;
CREATE POLICY "Users insert own attempts"
    ON public.attempts FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);

-- 8.4 user_item_state policies
DROP POLICY IF EXISTS "Users read own item state" ON public.user_item_state;
CREATE POLICY "Users read own item state"
    ON public.user_item_state FOR SELECT TO authenticated
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users modify own item state" ON public.user_item_state;
CREATE POLICY "Users modify own item state"
    ON public.user_item_state FOR ALL TO authenticated
    USING (auth.uid() = user_id OR public.is_admin())
    WITH CHECK (auth.uid() = user_id OR public.is_admin());

-- 8.5 user_topic_mastery policies
DROP POLICY IF EXISTS "Users read own topic mastery" ON public.user_topic_mastery;
CREATE POLICY "Users read own topic mastery"
    ON public.user_topic_mastery FOR SELECT TO authenticated
    USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "Users modify own topic mastery" ON public.user_topic_mastery;
CREATE POLICY "Users modify own topic mastery"
    ON public.user_topic_mastery FOR ALL TO authenticated
    USING (auth.uid() = user_id OR public.is_admin())
    WITH CHECK (auth.uid() = user_id OR public.is_admin());

-- 8.6 item_stats policies
DROP POLICY IF EXISTS "Anyone authenticated can read item stats" ON public.item_stats;
CREATE POLICY "Anyone authenticated can read item stats"
    ON public.item_stats FOR SELECT TO authenticated
    USING (true);

DROP POLICY IF EXISTS "Admins manage item stats" ON public.item_stats;
CREATE POLICY "Admins manage item stats"
    ON public.item_stats FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- 8.7 Grants & Revocations
REVOKE ALL ON public.items, public.sessions, public.attempts,
               public.user_item_state, public.user_topic_mastery, public.item_stats
FROM anon;

GRANT SELECT ON public.items, public.item_stats TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.sessions, public.user_item_state, public.user_topic_mastery TO authenticated;
GRANT SELECT, INSERT ON public.attempts TO authenticated;
REVOKE UPDATE, DELETE ON public.attempts FROM authenticated;

-- 9. Backfill from questions -------------------------------------------------
-- Backfill creates one items row per existing questions row.
-- Status is 'live' if approved or has an answer key; otherwise 'draft'.
INSERT INTO public.items (
    id,
    kind,
    source,
    source_id,
    topic,
    subtopic,
    status,
    version,
    content_hash,
    cluster_id,
    created_at
)
SELECT
    gen_random_uuid(),
    'mcq_bank',
    'questions',
    q.id::text,
    coalesce(nullif(btrim(q.topic), ''), nullif(btrim(q.subject), ''), 'General'),
    NULL,
    CASE 
        WHEN q.review_status = 'approved' OR (q.correct_answer IS NOT NULL AND btrim(q.correct_answer) <> '')
        THEN 'live'
        ELSE 'draft'
    END,
    1,
    encode(digest(lower(btrim(regexp_replace(coalesce(q.question_text, ''), '\s+', ' ', 'g'))), 'sha256'), 'hex'),
    gen_random_uuid(),
    coalesce(q.created_at, now())
FROM public.questions q
ON CONFLICT (source, source_id) DO NOTHING;

-- Initialize item_stats rows for all backfilled items
INSERT INTO public.item_stats (item_id)
SELECT id FROM public.items
ON CONFLICT (item_id) DO NOTHING;

COMMIT;

