-- Rollback Migration: 015_nightly_quality_loop.down.sql
-- Description: Reversible rollback for 015_nightly_quality_loop.sql.
--              Drops run_quality_loop RPC and item_review_queue table.

BEGIN;

DROP FUNCTION IF EXISTS public.run_quality_loop();
DROP TABLE IF EXISTS public.item_review_queue CASCADE;

-- Revert status constraint (moving any needs_review items to draft first)
UPDATE public.items SET status = 'draft' WHERE status = 'needs_review';
ALTER TABLE public.items DROP CONSTRAINT IF EXISTS items_status_check;
ALTER TABLE public.items ADD CONSTRAINT items_status_check 
    CHECK (status IN ('draft', 'live', 'retired'));

COMMIT;

