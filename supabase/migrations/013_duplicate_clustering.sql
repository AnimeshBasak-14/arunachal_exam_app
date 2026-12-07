-- Migration: 013_duplicate_clustering.sql
-- Description: Trigram-assisted duplicate clustering function (cluster_duplicates) and
--              one-time backfill clustering exact content_hash matches and near-duplicates
--              (pg_trgm similarity >= 0.90) into canonical cluster_ids without deleting data.
-- Reversible: Yes (see 013_duplicate_clustering.down.sql)

BEGIN;

-- 1. Ensure extensions and GIN trigram index exist ---------------------------
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

CREATE INDEX IF NOT EXISTS questions_text_trgm_gin_idx 
    ON public.questions USING gin (question_text gin_trgm_ops);

-- 2. Function: cluster_duplicates -------------------------------------------
CREATE OR REPLACE FUNCTION public.cluster_duplicates(
    p_similarity_threshold double precision DEFAULT 0.90
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_clusters_before integer;
    v_clusters_after integer;
    v_total_items integer;
    v_exact_updated integer := 0;
    v_trgm_updated integer := 0;
    v_pass_updated integer := 0;
    v_pass_count integer := 0;
BEGIN
    SELECT count(*), count(DISTINCT cluster_id)
    INTO v_total_items, v_clusters_before
    FROM public.items;

    -- Phase 1: Cluster exact normalized content_hash duplicates
    WITH canon AS (
        SELECT content_hash, min(id::text)::uuid AS canonical_cluster_id
        FROM public.items
        GROUP BY content_hash
        HAVING count(*) > 1
    )
    UPDATE public.items i
    SET cluster_id = c.canonical_cluster_id
    FROM canon c
    WHERE i.content_hash = c.content_hash
      AND i.cluster_id <> c.canonical_cluster_id;

    GET DIAGNOSTICS v_exact_updated = ROW_COUNT;

    -- Phase 2: Cluster near-duplicates using trigram similarity threshold
    -- Temporary threshold setting scoped to current transaction
    PERFORM set_config('pg_trgm.similarity_threshold', p_similarity_threshold::text, true);

    LOOP
        v_pass_count := v_pass_count + 1;

        WITH cluster_pairs AS (
            SELECT 
                least(i1.cluster_id::text, i2.cluster_id::text)::uuid AS target_cluster,
                greatest(i1.cluster_id::text, i2.cluster_id::text)::uuid AS source_cluster
            FROM public.items i1
            JOIN public.questions q1 ON (i1.source = 'questions' AND i1.source_id = q1.id::text)
            JOIN public.questions q2 ON (q1.id < q2.id AND q1.question_text % q2.question_text)
            JOIN public.items i2 ON (i2.source = 'questions' AND i2.source_id = q2.id::text)
            WHERE i1.cluster_id <> i2.cluster_id
              AND similarity(q1.question_text, q2.question_text) >= p_similarity_threshold
        ),
        unique_merges AS (
            SELECT source_cluster, min(target_cluster::text)::uuid AS target_cluster
            FROM cluster_pairs
            GROUP BY source_cluster
        )
        UPDATE public.items i
        SET cluster_id = m.target_cluster
        FROM unique_merges m
        WHERE i.cluster_id = m.source_cluster;

        GET DIAGNOSTICS v_pass_updated = ROW_COUNT;
        v_trgm_updated := v_trgm_updated + v_pass_updated;

        EXIT WHEN v_pass_updated = 0 OR v_pass_count > 10;
    END LOOP;

    SELECT count(DISTINCT cluster_id)
    INTO v_clusters_after
    FROM public.items;

    RETURN jsonb_build_object(
        'total_items', v_total_items,
        'clusters_before', v_clusters_before,
        'clusters_after', v_clusters_after,
        'clusters_reduced', (v_clusters_before - v_clusters_after),
        'exact_hash_items_merged', v_exact_updated,
        'trigram_items_merged', v_trgm_updated,
        'similarity_threshold', p_similarity_threshold,
        'convergence_passes', v_pass_count
    );
END;
$$;

-- 3. Security & Permissions --------------------------------------------------
REVOKE ALL ON FUNCTION public.cluster_duplicates(double precision) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.cluster_duplicates(double precision) TO authenticated;

-- 4. Execute one-time clustering job -----------------------------------------
SELECT public.cluster_duplicates(0.90);

COMMIT;

