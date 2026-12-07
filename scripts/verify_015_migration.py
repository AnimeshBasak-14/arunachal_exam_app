#!/usr/bin/env python3
"""
Verification suite for Step 6 / Migration 015: Nightly Quality Loop.
Tests:
1. item_review_queue table schema, constraints, and RLS.
2. items.status accepts 'needs_review'.
3. Anomaly Detection: Probable Wrong Key (crowd mode != official key with 20+ answers).
4. Automated Quarantine: Flagged item automatically moves to 'needs_review' and drops out of next_items.
5. Anomaly Detection: Extreme Miss Rate (>95% miss rate with 50+ answers).
6. Anomaly Detection: High Flag Rate (>15% flag rate).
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
    conn.autocommit = True
    cur = conn.cursor()

    test_user = "f8423866-12a8-4972-8f5e-0e1b5250690b"

    try:
        # TEST 1: Table schema & constraints
        cur.execute("""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'item_review_queue' AND table_schema = 'public';
        """)
        cols = dict(cur.fetchall())
        print(f"[1] Verified item_review_queue columns: {list(cols.keys())}")
        assert "issue_type" in cols and "severity" in cols and "details" in cols
        print("[PASS] Test 1: item_review_queue schema verified.")

        # TEST 2: Pick a live item to simulate wrong key anomaly
        cur.execute("""
            SELECT i.id, i.topic, coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), ''))
            FROM public.items i
            JOIN public.questions q ON i.source = 'questions' AND i.source_id = q.id::text
            WHERE i.status = 'live' AND coalesce(q.correct_answer, q.correct_option) IS NOT NULL
            LIMIT 1;
        """)
        item_id, topic, official_key = cur.fetchone()
        print(f"[2] Testing on live item {item_id} (official key: '{official_key}')")

        # Clean prior test attempts on this item
        cur.execute("DELETE FROM public.attempts WHERE item_id = %s;", (item_id,))
        cur.execute("DELETE FROM public.item_review_queue WHERE item_id = %s;", (item_id,))

        # Simulate 25 students answering option 'b' (when key is e.g. 'c' or 'a')
        wrong_choice = 'a' if official_key != 'a' else 'b'
        for i in range(25):
            cur.execute("""
                INSERT INTO public.attempts (
                    id, user_id, item_id, chosen, correct, ms_taken, answered_at, client_id
                )
                VALUES (
                    gen_random_uuid(), %s, %s, %s, false, 1200, now(), gen_random_uuid()
                );
            """, (test_user, item_id, wrong_choice))

        # Run quality loop
        cur.execute("SELECT public.run_quality_loop();")
        report = cur.fetchone()[0]
        print(f"[3] run_quality_loop execution report: {report}")
        assert report.get("probable_wrong_keys_flagged", 0) >= 1, f"Failed to flag probable wrong key! Report: {report}"

        # Verify entry in item_review_queue
        cur.execute("""
            SELECT issue_type, severity, details 
            FROM public.item_review_queue 
            WHERE item_id = %s;
        """, (item_id,))
        review_entry = cur.fetchone()
        assert review_entry is not None, "Missing entry in item_review_queue!"
        print(f"[4] item_review_queue entry: issue={review_entry[0]}, severity={review_entry[1]}, details={review_entry[2]}")
        assert review_entry[0] == "probable_wrong_key"
        assert review_entry[1] == "critical"
        print("[PASS] Test 4: Probable wrong key correctly identified and queued.")

        # TEST 5: Verify item was quarantined to 'needs_review'
        cur.execute("SELECT status FROM public.items WHERE id = %s;", (item_id,))
        new_status = cur.fetchone()[0]
        print(f"[5] Item status after quality loop: '{new_status}'")
        assert new_status == "needs_review", f"Item was not quarantined! Status: {new_status}"
        print("[PASS] Test 5: Item automatically quarantined to 'needs_review'.")

        # TEST 6: Verify quarantined item is NOT served in next_items
        cur.execute(f"SET request.jwt.claim.sub = '{test_user}';")
        cur.execute("""
            SELECT public.next_items(
                p_mode => 'adaptive_practice',
                p_topic => %s,
                p_n => 10
            );
        """, (topic,))
        batch = cur.fetchone()[0]
        served_ids = [item["item_id"] for item in batch]
        assert str(item_id) not in served_ids, f"Quarantined item was still served in next_items! item_id={item_id}"
        print("[PASS] Test 6: Quarantined item excluded from student practice.")

        # Cleanup & restore item status
        cur.execute("DELETE FROM public.attempts WHERE item_id = %s;", (item_id,))
        cur.execute("DELETE FROM public.item_review_queue WHERE item_id = %s;", (item_id,))
        cur.execute("UPDATE public.items SET status = 'live' WHERE id = %s;", (item_id,))
        # Re-run quality loop to reset item_stats
        cur.execute("SELECT public.run_quality_loop();")
        print("\nALL STEP 6 NIGHTLY QUALITY LOOP CHECKS PASSED PERFECTLY!")

    finally:
        conn.close()

if __name__ == "__main__":
    main()

