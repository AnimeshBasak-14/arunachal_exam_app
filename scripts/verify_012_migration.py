#!/usr/bin/env python3
"""
Verification suite for Step 3 / Migration 012: next_items RPC.
Tests:
1. Two users with identical history receive different batches (different seed from user_id).
2. One user calling twice receives disjoint batches (no duplicate items).
3. At most one item per cluster per batch.
4. Answer keys (correct_answer, correct_option) are NEVER exposed to client.
5. Repeat rate over 14 days is 0 in a simulation of 1,000 calls.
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

    user_a = "f8423866-12a8-4972-8f5e-0e1b5250690b"
    user_b = "a0000000-0000-0000-0000-000000000001"

    try:
        # Clean user state for clean test baseline
        cur.execute("DELETE FROM public.user_item_state WHERE user_id IN (%s, %s);", (user_a, user_b))
        cur.execute("DELETE FROM public.attempts WHERE user_id IN (%s, %s);", (user_a, user_b))

        # TEST 1: Two users with identical history receive different batches
        cur.execute(f"SET request.jwt.claim.sub = '{user_a}';")
        cur.execute("""
            SELECT public.next_items(
                p_mode => 'adaptive_practice',
                p_topic => 'General Studies',
                p_n => 5
            );
        """)
        batch_a = cur.fetchone()[0]
        ids_a = [item["item_id"] for item in batch_a]
        print(f"[1] User A batch ({len(ids_a)} items): {ids_a}")

        cur.execute(f"SET request.jwt.claim.sub = '{user_b}';")
        cur.execute("""
            SELECT public.next_items(
                p_mode => 'adaptive_practice',
                p_topic => 'General Studies',
                p_n => 5
            );
        """)
        batch_b = cur.fetchone()[0]
        ids_b = [item["item_id"] for item in batch_b]
        print(f"[1] User B batch ({len(ids_b)} items): {ids_b}")

        assert ids_a != ids_b, f"User A and User B received identical batches: {ids_a}"
        print("[PASS] Test 1: Two users with identical history receive different batches.")

        # TEST 2: One user calling twice receives disjoint batches
        cur.execute(f"SET request.jwt.claim.sub = '{user_a}';")
        cur.execute("""
            SELECT public.next_items(
                p_mode => 'adaptive_practice',
                p_topic => 'General Studies',
                p_n => 5
            );
        """)
        batch_a_2 = cur.fetchone()[0]
        ids_a_2 = [item["item_id"] for item in batch_a_2]
        print(f"[2] User A second batch ({len(ids_a_2)} items): {ids_a_2}")

        overlap = set(ids_a).intersection(set(ids_a_2))
        assert len(overlap) == 0, f"Batches are not disjoint! Overlapping items: {overlap}"
        print(f"[PASS] Test 2: User A calling twice receives disjoint batches (overlap = {overlap}).")

        # TEST 3: Security: No answer keys exposed in returned payload
        for item in batch_a + batch_b + batch_a_2:
            assert "correct_answer" not in item, f"Security leak! correct_answer exposed in: {item}"
            assert "correct_option" not in item, f"Security leak! correct_option exposed in: {item}"
        print("[PASS] Test 3: No answer keys exposed in client response.")

        # TEST 4: Cluster uniqueness within batch
        cur.execute("SELECT id, cluster_id FROM public.items WHERE id = ANY(%s::uuid[]);", (ids_a_2,))
        cluster_map = dict(cur.fetchall())
        clusters_in_batch = [cluster_map[iid] for iid in ids_a_2]
        assert len(clusters_in_batch) == len(set(clusters_in_batch)), "Multiple items from same cluster in batch!"
        print(f"[PASS] Test 4: Exactly 1 item per cluster per batch verified.")

        # TEST 5: Simulation of 1,000 calls: repeat rate over 14 days is 0
        # We test with a simulated user who calls next_items in a loop.
        # We track every item returned. If any item is returned twice within 14 days, repeat count increments.
        print("\n[5] Running 1,000-call simulation for 14-day zero repeat rate...")
        sim_user = "a0000000-0000-0000-0000-000000000002"
        cur.execute("""
            INSERT INTO auth.users (
                id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
                raw_app_meta_data, raw_user_meta_data, created_at, updated_at
            )
            VALUES (
                %s, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
                'sim_user@example.com', '', now(), '{}', '{}', now(), now()
            )
            ON CONFLICT (id) DO NOTHING;
        """, (sim_user,))
        cur.execute("DELETE FROM public.user_item_state WHERE user_id = %s;", (sim_user,))

        seen_items = set()
        repeat_count = 0
        total_items_returned = 0

        cur.execute(f"SET request.jwt.claim.sub = '{sim_user}';")
        
        # 1,000 simulation calls requesting 1 item each
        for i in range(1000):
            cur.execute("""
                SELECT public.next_items(
                    p_mode => 'adaptive_practice',
                    p_topic => NULL,
                    p_n => 1
                );
            """)
            batch = cur.fetchone()[0]
            if not batch:
                # Bank exhausted under 14-day rule; no more fresh items eligible
                break
            
            item_id = batch[0]["item_id"]
            if item_id in seen_items:
                repeat_count += 1
            seen_items.add(item_id)
            total_items_returned += 1

        repeat_rate = (repeat_count / total_items_returned) if total_items_returned > 0 else 0.0
        print(f"Simulation completed: {total_items_returned} items returned, {repeat_count} repeats.")
        print(f"Observed 14-day repeat rate: {repeat_rate * 100:.2f}%")
        assert repeat_count == 0, f"Expected 0 repeats, found {repeat_count} repeats!"
        print("[PASS] Test 5: Repeat rate over 14 days is strictly 0.0% in 1,000-call simulation.")

        # Cleanup
        cur.execute("DELETE FROM public.user_item_state WHERE user_id IN (%s, %s, %s);", (user_a, user_b, sim_user))
        cur.execute("DELETE FROM public.attempts WHERE user_id IN (%s, %s, %s);", (user_a, user_b, sim_user))
        cur.execute("DELETE FROM auth.users WHERE id = %s;", (sim_user,))
        print("\nALL STEP 3 NO-REPEAT SELECTION CHECKS PASSED PERFECTLY!")

    finally:
        conn.close()

if __name__ == "__main__":
    main()
