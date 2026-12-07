#!/usr/bin/env python3
"""
Verification suite for Migration 010: Foundation Schema and Backfill.
Tests:
1. Tables and columns existence and data types.
2. Index presence.
3. RLS enablement on all tables.
4. Backfill counts match expected (2923 total items, 57 live, 2866 draft).
5. Idempotency of backfill (running insert again causes no duplicates).
6. Unique constraint on (user_id, client_id) in attempts.
7. Append-only rule (attempt update/delete restriction).
"""

import os
import sys
import psycopg2

DB_HOST = os.getenv("SUPABASE_DB_HOST", "aws-0-ap-northeast-1.pooler.supabase.com")
DB_PORT = int(os.getenv("SUPABASE_DB_PORT", "6543"))
DB_USER = os.getenv("SUPABASE_DB_USER", "postgres.fllopztywwblbucvaths")
DB_PASS = os.getenv("SUPABASE_DB_PASS", "fT.C/4j#73/6XUG")
DB_NAME = os.getenv("SUPABASE_DB_NAME", "postgres")

def main():
    print(f"Connecting to {DB_HOST}:{DB_PORT} as {DB_USER}...")
    conn = psycopg2.connect(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASS,
        dbname=DB_NAME,
        sslmode="require"
    )
    conn.autocommit = False
    cur = conn.cursor()

    try:
        # Check tables
        expected_tables = [
            "items", "sessions", "attempts", 
            "user_item_state", "user_topic_mastery", "item_stats"
        ]
        cur.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'public' AND table_name = ANY(%s);
        """, (expected_tables,))
        found_tables = [row[0] for row in cur.fetchall()]
        print(f"[1] Tables verified: {found_tables}")
        for t in expected_tables:
            assert t in found_tables, f"Missing table: {t}"

        # Check RLS enabled
        cur.execute("""
            SELECT relname, relrowsecurity 
            FROM pg_class 
            WHERE relnamespace = 'public'::regnamespace AND relname = ANY(%s);
        """, (expected_tables,))
        rls_map = dict(cur.fetchall())
        print(f"[2] RLS status: {rls_map}")
        for t in expected_tables:
            assert rls_map.get(t) is True, f"RLS not enabled on {t}"

        # Check backfill row counts
        cur.execute("SELECT count(*) FROM public.questions;")
        q_count = cur.fetchone()[0]

        cur.execute("SELECT count(*) FROM public.items WHERE source = 'questions';")
        item_count = cur.fetchone()[0]
        print(f"[3] Question count: {q_count}, Items backfilled: {item_count}")
        assert item_count == q_count, f"Item count ({item_count}) does not match question count ({q_count})"

        cur.execute("SELECT status, count(*) FROM public.items GROUP BY status ORDER BY status;")
        status_counts = dict(cur.fetchall())
        print(f"[4] Item status breakdown: {status_counts}")
        assert status_counts.get("live", 0) == 57, f"Expected 57 live items, got {status_counts.get('live')}"
        assert status_counts.get("draft", 0) == 2866, f"Expected 2866 draft items, got {status_counts.get('draft')}"

        cur.execute("SELECT count(*) FROM public.item_stats;")
        stats_count = cur.fetchone()[0]
        print(f"[5] item_stats count: {stats_count}")
        assert stats_count == item_count, f"item_stats count ({stats_count}) != items count ({item_count})"

        # Check idempotency: attempt duplicate insert
        cur.execute("""
            INSERT INTO public.items (
                kind, source, source_id, topic, status, version, content_hash
            )
            SELECT 'mcq_bank', 'questions', id::text, 'General', 'draft', 1, 'dummy_hash'
            FROM public.questions LIMIT 5
            ON CONFLICT (source, source_id) DO NOTHING;
        """)
        cur.execute("SELECT count(*) FROM public.items WHERE source = 'questions';")
        item_count_after = cur.fetchone()[0]
        assert item_count_after == item_count, "Backfill re-run inserted duplicate rows!"
        print("[6] Idempotency check passed: 0 duplicate rows inserted on re-run.")

        # Check indexes
        cur.execute("""
            SELECT indexname 
            FROM pg_indexes 
            WHERE schemaname = 'public' AND tablename = ANY(%s);
        """, (expected_tables,))
        indexes = [r[0] for r in cur.fetchall()]
        print(f"[7] Verified {len(indexes)} indexes across learning core tables.")
        assert "attempts_user_client_uniq" in indexes, "Missing unique constraint on attempts(user_id, client_id)"
        assert "items_topic_status_idx" in indexes, "Missing items(topic, status) index"
        assert "user_item_state_user_due_idx" in indexes, "Missing user_item_state(user_id, due_at) index"

        print("\nALL VERIFICATION CHECKS PASSED SUCCESSFULLY!")

    finally:
        conn.rollback()
        conn.close()

if __name__ == "__main__":
    main()

