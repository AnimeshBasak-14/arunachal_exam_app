-- SQL Test Suite for Step 3: No-repeat question selection (next_items RPC)
-- Can be run in Supabase SQL Editor or psql CLI.

DO $$
DECLARE
    v_user_a uuid := 'f8423866-12a8-4972-8f5e-0e1b5250690b';
    v_user_b uuid := 'a0000000-0000-0000-0000-000000000001';
    v_batch_a jsonb;
    v_batch_b jsonb;
    v_batch_a2 jsonb;
    v_count_a int;
    v_count_b int;
    v_count_a2 int;
    v_item jsonb;
BEGIN
    -- Clean user state for clean test baseline
    DELETE FROM public.user_item_state WHERE user_id IN (v_user_a, v_user_b);
    DELETE FROM public.attempts WHERE user_id IN (v_user_a, v_user_b);

    ---------------------------------------------------------------------------
    -- TEST 1: Two users with identical history receive different batches
    ---------------------------------------------------------------------------
    PERFORM set_config('request.jwt.claim.sub', v_user_a::text, true);
    v_batch_a := public.next_items(p_mode => 'adaptive_practice', p_topic => 'General Studies', p_n => 5);
    v_count_a := jsonb_array_length(v_batch_a);

    PERFORM set_config('request.jwt.claim.sub', v_user_b::text, true);
    v_batch_b := public.next_items(p_mode => 'adaptive_practice', p_topic => 'General Studies', p_n => 5);
    v_count_b := jsonb_array_length(v_batch_b);

    IF v_count_a <> 5 OR v_count_b <> 5 THEN
        RAISE EXCEPTION 'Test 1 Failed: Expected 5 items for both users (got user_a=%, user_b=%)', v_count_a, v_count_b;
    END IF;

    IF v_batch_a = v_batch_b THEN
        RAISE EXCEPTION 'Test 1 Failed: User A and User B received identical batches!';
    END IF;
    RAISE NOTICE '[PASS] Test 1: Two users with identical history receive different batches.';

    ---------------------------------------------------------------------------
    -- TEST 2: One user calling twice receives disjoint batches
    ---------------------------------------------------------------------------
    PERFORM set_config('request.jwt.claim.sub', v_user_a::text, true);
    v_batch_a2 := public.next_items(p_mode => 'adaptive_practice', p_topic => 'General Studies', p_n => 5);
    v_count_a2 := jsonb_array_length(v_batch_a2);

    IF v_count_a2 <> 5 THEN
        RAISE EXCEPTION 'Test 2 Failed: Expected 5 items for User A call 2, got %', v_count_a2;
    END IF;

    -- Ensure no overlapping items between batch_a and batch_a2
    FOR v_item IN SELECT * FROM jsonb_array_elements(v_batch_a)
    LOOP
        IF v_batch_a2 @> jsonb_build_array(jsonb_build_object('item_id', v_item->'item_id')) THEN
            RAISE EXCEPTION 'Test 2 Failed: Item % repeated in second batch!', v_item->>'item_id';
        END IF;
    END LOOP;
    RAISE NOTICE '[PASS] Test 2: User A calling twice receives disjoint batches (0 repeats).';

    ---------------------------------------------------------------------------
    -- TEST 3: Security: No answer keys exposed in client response
    ---------------------------------------------------------------------------
    FOR v_item IN SELECT * FROM jsonb_array_elements(v_batch_a)
    LOOP
        IF v_item ? 'correct_answer' OR v_item ? 'correct_option' THEN
            RAISE EXCEPTION 'Test 3 Failed: Answer key exposed in payload: %', v_item;
        END IF;
    END LOOP;
    RAISE NOTICE '[PASS] Test 3: No answer keys exposed in returned items.';

    -- Clean up test records
    DELETE FROM public.user_item_state WHERE user_id IN (v_user_a, v_user_b);
    DELETE FROM public.attempts WHERE user_id IN (v_user_a, v_user_b);

    RAISE NOTICE '---------------------------------------------------------';
    RAISE NOTICE 'ALL STEP 3 NO-REPEAT SELECTION TESTS PASSED SUCCESSFULLY!';
    RAISE NOTICE '---------------------------------------------------------';
END $$;

