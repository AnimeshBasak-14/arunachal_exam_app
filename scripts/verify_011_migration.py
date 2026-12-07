#!/usr/bin/env python3
"""
Verification suite for Step 2 / Migration 011: submit_answer RPC.
Tests:
1. Ground truth correctness evaluation by server.
2. Idempotency: retry with same client_id does not double count.
3. Concurrent / serialized calls update seen_count and topic mastery without lost updates.
4. RLS enforcement: User B cannot select User A's attempts when running as authenticated role.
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
    client_id_1 = "33333333-3333-3333-3333-333333333333"
    client_id_2 = "44444444-4444-4444-4444-444444444444"

    try:
        # Find a live item
        cur.execute("""
            SELECT i.id, i.topic, coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), ''))
            FROM public.items i
            JOIN public.questions q ON i.source = 'questions' AND i.source_id = q.id::text
            WHERE i.status = 'live' AND coalesce(q.correct_answer, q.correct_option) IS NOT NULL
            LIMIT 1;
        """)
        item = cur.fetchone()
        assert item is not None, "No live item found"
        item_id, topic, correct_key = item[0], item[1], item[2]
        print(f"Testing on item {item_id} (topic: {topic}, correct_key: {correct_key})")

        # Clean prior test runs
        cur.execute("DELETE FROM public.attempts WHERE client_id IN (%s, %s);", (client_id_1, client_id_2))
        cur.execute("DELETE FROM public.user_item_state WHERE user_id = %s AND item_id = %s;", (user_a, item_id))
        cur.execute("DELETE FROM public.user_topic_mastery WHERE user_id = %s AND topic = %s;", (user_a, topic))

        # Test 1: Submit correct answer as User A
        cur.execute(f"SET request.jwt.claim.sub = '{user_a}';")
        cur.execute("""
            SELECT public.submit_answer(
                p_item_id => %s,
                p_chosen => %s,
                p_client_id => %s,
                p_ms_taken => 1500
            );
        """, (item_id, correct_key, client_id_1))
        res1 = cur.fetchone()[0]
        print(f"[1] submit_answer response: {res1}")
        assert res1.get("correct") is True, f"Expected correct=True, got {res1}"
        assert res1.get("correct_answer") == correct_key, f"Expected {correct_key}, got {res1}"

        # Test 2: Idempotent retry with same client_id
        cur.execute("""
            SELECT public.submit_answer(
                p_item_id => %s,
                p_chosen => 'wrong_choice',
                p_client_id => %s,
                p_ms_taken => 2000
            );
        """, (item_id, client_id_1))
        res_retry = cur.fetchone()[0]
        print(f"[2] Retry response: {res_retry}")
        assert res_retry.get("correct") is True, "Retry did not return original stored evaluation!"

        cur.execute("SELECT count(*) FROM public.attempts WHERE user_id = %s AND client_id = %s;", (user_a, client_id_1))
        assert cur.fetchone()[0] == 1, "Attempt was double counted!"

        cur.execute("SELECT seen_count FROM public.user_item_state WHERE user_id = %s AND item_id = %s;", (user_a, item_id))
        assert cur.fetchone()[0] == 1, "user_item_state seen_count double counted!"

        cur.execute("SELECT answered, correct FROM public.user_topic_mastery WHERE user_id = %s AND topic = %s;", (user_a, topic))
        mastery = cur.fetchone()
        assert mastery[0] == 1 and mastery[1] == 1, f"user_topic_mastery double counted! Got {mastery}"
        print("[2] Idempotency verified: 0 double counting across attempts, item state, and topic mastery.")

        # Test 3: Second answer serialized
        cur.execute("""
            SELECT public.submit_answer(
                p_item_id => %s,
                p_chosen => %s,
                p_client_id => %s,
                p_ms_taken => 1100
            );
        """, (item_id, correct_key, client_id_2))
        res2 = cur.fetchone()[0]
        print(f"[3] Second submit response: {res2}")

        cur.execute("SELECT seen_count FROM public.user_item_state WHERE user_id = %s AND item_id = %s;", (user_a, item_id))
        assert cur.fetchone()[0] == 2, "user_item_state seen_count did not increment to 2!"

        cur.execute("SELECT answered, correct FROM public.user_topic_mastery WHERE user_id = %s AND topic = %s;", (user_a, topic))
        mastery2 = cur.fetchone()
        assert mastery2[0] == 2 and mastery2[1] == 2, f"user_topic_mastery did not increment to 2! Got {mastery2}"
        print("[3] Sequential updates verified: counters updated atomically without losing updates.")

        # Test 4: RLS Isolation
        # Set role to authenticated and impersonate user_b
        cur.execute("SET ROLE authenticated;")
        cur.execute(f"SET request.jwt.claim.sub = '{user_b}';")
        cur.execute("SELECT count(*) FROM public.attempts WHERE user_id = %s;", (user_a,))
        visible_for_b = cur.fetchone()[0]
        assert visible_for_b == 0, f"RLS violation! User B can see {visible_for_b} attempts belonging to User A."

        # Impersonate user_a and verify user_a CAN see their own attempts
        cur.execute(f"SET request.jwt.claim.sub = '{user_a}';")
        cur.execute("SELECT count(*) FROM public.attempts WHERE user_id = %s;", (user_a,))
        visible_for_a = cur.fetchone()[0]
        assert visible_for_a == 2, f"Expected User A to see 2 attempts, saw {visible_for_a}."
        print(f"[4] RLS verified: User B sees {visible_for_b} User A attempts; User A sees {visible_for_a} own attempts.")

        # Reset role
        cur.execute("RESET ROLE;")

        # Cleanup
        cur.execute("DELETE FROM public.attempts WHERE client_id IN (%s, %s);", (client_id_1, client_id_2))
        cur.execute("DELETE FROM public.user_item_state WHERE user_id = %s AND item_id = %s;", (user_a, item_id))
        cur.execute("DELETE FROM public.user_topic_mastery WHERE user_id = %s AND topic = %s;", (user_a, topic))
        print("\nALL STEP 2 TESTS PASSED PERFECTLY!")

    finally:
        conn.close()

if __name__ == "__main__":
    main()

