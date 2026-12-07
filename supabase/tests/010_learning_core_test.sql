-- Test suite for Migration 010: Foundation Schema and Backfill
-- Can be run in Supabase SQL Editor or psql CLI.
-- Command: psql "postgresql://postgres.fllopztywwblbucvaths:<PASSWORD>@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres" -f 010_learning_core_test.sql

DO $$
DECLARE
    v_item_count integer;
    v_live_count integer;
    v_draft_count integer;
    v_q_count integer;
    v_stats_count integer;
    v_rls_count integer;
BEGIN
    -- 1. Check all tables exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'items') THEN
        RAISE EXCEPTION 'Table public.items missing';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'sessions') THEN
        RAISE EXCEPTION 'Table public.sessions missing';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'attempts') THEN
        RAISE EXCEPTION 'Table public.attempts missing';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'user_item_state') THEN
        RAISE EXCEPTION 'Table public.user_item_state missing';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'user_topic_mastery') THEN
        RAISE EXCEPTION 'Table public.user_topic_mastery missing';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'item_stats') THEN
        RAISE EXCEPTION 'Table public.item_stats missing';
    END IF;
    RAISE NOTICE '[PASS] Step 1.1: All 6 learning core tables exist.';

    -- 2. Check RLS is enabled on all tables
    SELECT count(*) INTO v_rls_count
    FROM pg_class
    WHERE relnamespace = 'public'::regnamespace
      AND relname IN ('items', 'sessions', 'attempts', 'user_item_state', 'user_topic_mastery', 'item_stats')
      AND relrowsecurity = true;

    IF v_rls_count <> 6 THEN
        RAISE EXCEPTION 'RLS is not enabled on all 6 tables (found % enabled)', v_rls_count;
    END IF;
    RAISE NOTICE '[PASS] Step 1.2: RLS verified enabled on all 6 tables.';

    -- 3. Check backfill consistency
    SELECT count(*) INTO v_q_count FROM public.questions;
    SELECT count(*) INTO v_item_count FROM public.items WHERE source = 'questions';

    IF v_item_count <> v_q_count THEN
        RAISE EXCEPTION 'Backfill count mismatch: questions=%, items=%', v_q_count, v_item_count;
    END IF;

    SELECT count(*) INTO v_live_count FROM public.items WHERE status = 'live';
    SELECT count(*) INTO v_draft_count FROM public.items WHERE status = 'draft';

    IF v_live_count <> 57 THEN
        RAISE EXCEPTION 'Expected 57 live items, got %', v_live_count;
    END IF;
    IF v_draft_count <> 2866 THEN
        RAISE EXCEPTION 'Expected 2866 draft items, got %', v_draft_count;
    END IF;
    RAISE NOTICE '[PASS] Step 1.3: Backfill verified (2923 items: 57 live, 2866 draft).';

    -- 4. Check item_stats synchronization
    SELECT count(*) INTO v_stats_count FROM public.item_stats;
    IF v_stats_count <> v_item_count THEN
        RAISE EXCEPTION 'item_stats count (%) does not match items count (%)', v_stats_count, v_item_count;
    END IF;
    RAISE NOTICE '[PASS] Step 1.4: item_stats initialized for all 2923 items.';

    -- 5. Test unique constraint on attempts (user_id, client_id)
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'attempts_user_client_uniq'
    ) THEN
        RAISE EXCEPTION 'Missing unique constraint attempts_user_client_uniq';
    END IF;
    RAISE NOTICE '[PASS] Step 1.5: Unique constraint (user_id, client_id) on attempts verified.';

    -- 6. Test indexes
    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'attempts_user_answered_idx') THEN
        RAISE EXCEPTION 'Missing index attempts_user_answered_idx';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'user_item_state_user_due_idx') THEN
        RAISE EXCEPTION 'Missing index user_item_state_user_due_idx';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'items_topic_status_idx') THEN
        RAISE EXCEPTION 'Missing index items_topic_status_idx';
    END IF;
    RAISE NOTICE '[PASS] Step 1.6: Performance and selection indexes verified.';

    RAISE NOTICE '---------------------------------------------------------';
    RAISE NOTICE 'ALL STEP 1 VERIFICATION CHECKS COMPLETED SUCCESSFULLY!';
    RAISE NOTICE '---------------------------------------------------------';
END $$;

