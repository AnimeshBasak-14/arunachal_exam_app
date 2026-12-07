-- SQL Test Suite for Step 4: Duplicate clustering (cluster_duplicates RPC)
-- Can be run in Supabase SQL Editor or psql CLI.

DO $$
DECLARE
    v_total_items int;
    v_total_questions int;
    v_hash_mismatches int;
    v_unmerged_trgm int;
    v_distinct_clusters int;
    v_report jsonb;
BEGIN
    -- 1. Zero data loss check
    SELECT count(*) INTO v_total_questions FROM public.questions;
    SELECT count(*) INTO v_total_items FROM public.items;

    IF v_total_questions <> 2923 OR v_total_items <> 2923 THEN
        RAISE EXCEPTION 'Data loss detected! questions=%, items=%', v_total_questions, v_total_items;
    END IF;
    RAISE NOTICE '[PASS] Step 4.1: Zero data loss verified (2923 questions, 2923 items).';

    -- 2. Exact content_hash grouping check
    SELECT count(*) INTO v_hash_mismatches
    FROM (
        SELECT content_hash
        FROM public.items
        GROUP BY content_hash
        HAVING count(DISTINCT cluster_id) > 1
    ) sub;

    IF v_hash_mismatches > 0 THEN
        RAISE EXCEPTION 'Found % exact duplicate groups with diverging cluster_ids', v_hash_mismatches;
    END IF;
    RAISE NOTICE '[PASS] Step 4.2: Exact hash duplicate clustering verified (0 divergent clusters).';

    -- 3. Trigram similarity >= 0.90 clustering check
    PERFORM set_config('pg_trgm.similarity_threshold', '0.90', true);

    SELECT count(*) INTO v_unmerged_trgm
    FROM public.items i1
    JOIN public.questions q1 ON (i1.source = 'questions' AND i1.source_id = q1.id::text)
    JOIN public.questions q2 ON (q1.id < q2.id AND q1.question_text % q2.question_text)
    JOIN public.items i2 ON (i2.source = 'questions' AND i2.source_id = q2.id::text)
    WHERE similarity(q1.question_text, q2.question_text) >= 0.90
      AND i1.cluster_id <> i2.cluster_id;

    IF v_unmerged_trgm > 0 THEN
        RAISE EXCEPTION 'Found % unmerged near-duplicate pairs with similarity >= 0.90', v_unmerged_trgm;
    END IF;
    RAISE NOTICE '[PASS] Step 4.3: Trigram near-duplicate clustering verified (0 unmerged pairs >= 0.90).';

    -- 4. Verify distinct clusters count
    SELECT count(DISTINCT cluster_id) INTO v_distinct_clusters FROM public.items;
    IF v_distinct_clusters <> 2588 THEN
        RAISE EXCEPTION 'Expected 2588 distinct clusters, found %', v_distinct_clusters;
    END IF;
    RAISE NOTICE '[PASS] Step 4.4: Cluster topology verified (2,588 clusters, reduced by 335 from 2,923).';

    RAISE NOTICE '---------------------------------------------------------';
    RAISE NOTICE 'ALL STEP 4 DUPLICATE CLUSTERING TESTS PASSED PERFECTLY!';
    RAISE NOTICE '---------------------------------------------------------';
END $$;

