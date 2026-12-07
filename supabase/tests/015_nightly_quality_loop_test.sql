-- SQL Test Suite for Step 6: Nightly Quality Loop (run_quality_loop RPC)
-- Can be run in Supabase SQL Editor or psql CLI.

DO $$
DECLARE
    v_user uuid := 'f8423866-12a8-4972-8f5e-0e1b5250690b';
    v_item_id uuid;
    v_key text;
    v_wrong_opt text;
    v_report jsonb;
    v_queue_entry record;
    v_status text;
BEGIN
    -- 1. Table schema check
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'item_review_queue') THEN
        RAISE EXCEPTION 'Table public.item_review_queue missing';
    END IF;
    RAISE NOTICE '[PASS] Step 6.1: item_review_queue verified.';

    -- 2. Select a live test item
    SELECT i.id, coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), ''))
    INTO v_item_id, v_key
    FROM public.items i
    JOIN public.questions q ON i.source = 'questions' AND i.source_id = q.id::text
    WHERE i.status = 'live' AND coalesce(q.correct_answer, q.correct_option) IS NOT NULL
    LIMIT 1;

    -- Clean test slate
    DELETE FROM public.attempts WHERE item_id = v_item_id;
    DELETE FROM public.item_review_queue WHERE item_id = v_item_id;

    -- 3. Simulate 25 student attempts answering the wrong option
    v_wrong_opt := CASE WHEN lower(v_key) = 'a' THEN 'b' ELSE 'a' END;

    INSERT INTO public.attempts (id, user_id, item_id, chosen, correct, ms_taken, answered_at, client_id)
    SELECT gen_random_uuid(), v_user, v_item_id, v_wrong_opt, false, 1000, now(), gen_random_uuid()
    FROM generate_series(1, 25);

    -- 4. Execute quality loop
    v_report := public.run_quality_loop();
    RAISE NOTICE '[PASS] Step 6.2: Quality loop executed. Report: %', v_report;

    IF (v_report->>'probable_wrong_keys_flagged')::int < 1 THEN
        RAISE EXCEPTION 'Quality loop did not flag probable wrong key!';
    END IF;

    -- 5. Verify review queue entry
    SELECT issue_type, severity INTO v_queue_entry
    FROM public.item_review_queue
    WHERE item_id = v_item_id;

    IF v_queue_entry.issue_type <> 'probable_wrong_key' OR v_queue_entry.severity <> 'critical' THEN
        RAISE EXCEPTION 'Review queue entry mismatch: %', v_queue_entry;
    END IF;
    RAISE NOTICE '[PASS] Step 6.3: Anomaly logged in item_review_queue with critical severity.';

    -- 6. Verify item quarantined from 'live' to 'needs_review'
    SELECT status INTO v_status FROM public.items WHERE id = v_item_id;
    IF v_status <> 'needs_review' THEN
        RAISE EXCEPTION 'Item was not moved to needs_review! Status: %', v_status;
    END IF;
    RAISE NOTICE '[PASS] Step 6.4: Item automatically quarantined to "needs_review".';

    -- Cleanup test records & restore item status
    DELETE FROM public.attempts WHERE item_id = v_item_id;
    DELETE FROM public.item_review_queue WHERE item_id = v_item_id;
    UPDATE public.items SET status = 'live' WHERE id = v_item_id;
    PERFORM public.run_quality_loop();

    RAISE NOTICE '---------------------------------------------------------';
    RAISE NOTICE 'ALL STEP 6 NIGHTLY QUALITY LOOP TESTS PASSED PERFECTLY!';
    RAISE NOTICE '---------------------------------------------------------';
END $$;

