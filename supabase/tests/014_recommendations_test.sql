-- SQL Test Suite for Step 5: Recommendations (rec_weights & get_focus RPC)
-- Can be run in Supabase SQL Editor or psql CLI.

DO $$
DECLARE
    v_user uuid := 'f8423866-12a8-4972-8f5e-0e1b5250690b';
    v_focus jsonb;
    v_first_topic text;
    v_first_reason text;
    v_mu double precision;
    v_sigma double precision;
BEGIN
    -- 1. rec_weights check
    IF NOT EXISTS (SELECT 1 FROM public.rec_weights WHERE key = 'w_need') THEN
        RAISE EXCEPTION 'Table public.rec_weights missing w_need';
    END IF;
    RAISE NOTICE '[PASS] Step 5.1: rec_weights verified.';

    -- 2. Clean user topic mastery
    DELETE FROM public.user_topic_mastery WHERE user_id = v_user;

    -- 3. Simulate weak performance in General Studies
    INSERT INTO public.user_topic_mastery (user_id, topic, mu, sigma, answered, correct, updated_at)
    VALUES (v_user, 'General Studies', 14.0, 3.0, 10, 2, now());

    PERFORM set_config('request.jwt.claim.sub', v_user::text, true);

    -- Call get_focus
    v_focus := public.get_focus();
    IF jsonb_array_length(v_focus) <> 3 THEN
        RAISE EXCEPTION 'Expected 3 focus topics, got %', jsonb_array_length(v_focus);
    END IF;

    v_first_topic := v_focus->0->>'topic';
    v_first_reason := v_focus->0->>'reason';

    IF v_first_topic <> 'General Studies' THEN
        RAISE EXCEPTION 'Expected General Studies as #1 focus, got %', v_first_topic;
    END IF;
    RAISE NOTICE '[PASS] Step 5.2: get_focus prioritized weak topic (%): "%"', v_first_topic, v_first_reason;

    -- 4. Test apply_mastery_decay
    UPDATE public.user_topic_mastery
    SET updated_at = now() - interval '10 days', mu = 35.0, sigma = 2.0
    WHERE user_id = v_user;

    PERFORM public.apply_mastery_decay(v_user);

    SELECT mu, sigma INTO v_mu, v_sigma FROM public.user_topic_mastery WHERE user_id = v_user;
    IF v_mu >= 35.0 OR v_sigma <= 2.0 THEN
        RAISE EXCEPTION 'Decay failed: mu=%, sigma=%', v_mu, v_sigma;
    END IF;
    RAISE NOTICE '[PASS] Step 5.3: Bayesian time decay verified (mu decayed to %, sigma expanded to %).', v_mu, v_sigma;

    -- Clean up test records
    DELETE FROM public.user_topic_mastery WHERE user_id = v_user;

    RAISE NOTICE '---------------------------------------------------------';
    RAISE NOTICE 'ALL STEP 5 RECOMMENDATION TESTS PASSED PERFECTLY!';
    RAISE NOTICE '---------------------------------------------------------';
END $$;

