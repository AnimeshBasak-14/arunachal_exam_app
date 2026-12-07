-- Rollback Migration: 010_learning_core.down.sql
-- Description: Reversible rollback for 010_learning_core.sql. Drops all tables created
--              in the migration and restores pre-migration state cleanly.

BEGIN;

-- 1. Drop foreign-key dependent child tables first
DROP TABLE IF EXISTS public.item_stats CASCADE;
DROP TABLE IF EXISTS public.user_topic_mastery CASCADE;
DROP TABLE IF EXISTS public.user_item_state CASCADE;
DROP TABLE IF EXISTS public.attempts CASCADE;
DROP TABLE IF EXISTS public.sessions CASCADE;

-- 2. Drop core items table
DROP TABLE IF EXISTS public.items CASCADE;

COMMIT;

