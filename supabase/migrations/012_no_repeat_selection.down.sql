-- Rollback Migration: 012_no_repeat_selection.down.sql
-- Description: Reversible rollback for 012_no_repeat_selection.sql. Drops next_items RPC
--              and drops shown_item_ids column from sessions.

BEGIN;

DROP FUNCTION IF EXISTS public.next_items(text, text, integer, uuid);

ALTER TABLE public.sessions
    DROP COLUMN IF EXISTS shown_item_ids;

COMMIT;

