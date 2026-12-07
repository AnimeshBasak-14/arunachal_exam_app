-- Rollback Migration: 013_duplicate_clustering.down.sql
-- Description: Reversible rollback for 013_duplicate_clustering.sql. Resets cluster_id
--              back to individual item id, drops cluster_duplicates RPC, and drops GIN index.

BEGIN;

-- 1. Reset cluster_id to each item's individual unique ID
UPDATE public.items
SET cluster_id = id;

-- 2. Drop RPC
DROP FUNCTION IF EXISTS public.cluster_duplicates(double precision);

-- 3. Drop index
DROP INDEX IF EXISTS public.questions_text_trgm_gin_idx;

COMMIT;

