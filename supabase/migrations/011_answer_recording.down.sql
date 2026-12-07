-- Rollback Migration: 011_answer_recording.down.sql
-- Description: Reversible rollback for 011_answer_recording.sql. Drops the submit_answer RPC.

BEGIN;

DROP FUNCTION IF EXISTS public.submit_answer(uuid, text, uuid, integer, uuid);

COMMIT;

