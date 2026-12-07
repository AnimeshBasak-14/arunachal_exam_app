-- Rollback Migration: 014_recommendations.down.sql
-- Description: Reversible rollback for 014_recommendations.sql. Drops get_focus RPC,
--              apply_mastery_decay function, and rec_weights table.

BEGIN;

DROP FUNCTION IF EXISTS public.get_focus(uuid);
DROP FUNCTION IF EXISTS public.apply_mastery_decay(uuid);
DROP TABLE IF EXISTS public.rec_weights CASCADE;

COMMIT;

