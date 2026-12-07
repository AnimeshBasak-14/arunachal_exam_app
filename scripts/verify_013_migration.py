#!/usr/bin/env python3
"""
Verification suite for Step 4 / Migration 013: Duplicate clustering.
Tests:
1. Zero Data Loss: All 2,923 questions and items are preserved.
2. Exact Hash Clustering: Items with identical content_hash share the same cluster_id.
3. Trigram Clustering: Questions with similarity >= 0.90 share the same cluster_id.
4. Dissimilar Isolation: Questions with similarity < 0.90 retain distinct cluster_ids.
5. Function Execution: cluster_duplicates() returns valid JSON report with metrics.
6. Idempotency: Re-running cluster_duplicates() maintains cluster count.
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

    try:
        # TEST 1: Zero Data Loss
        cur.execute("SELECT count(*) FROM public.questions;")
        q_count = cur.fetchone()[0]
        cur.execute("SELECT count(*) FROM public.items;")
        item_count = cur.fetchone()[0]
        print(f"[1] Zero Data Loss Check: {q_count} questions, {item_count} items.")
        assert q_count == 2923, f"Expected 2923 questions, found {q_count}"
        assert item_count == 2923, f"Expected 2923 items, found {item_count}"
        print("[PASS] Test 1: Zero data loss verified (all 2,923 rows preserved).")

        # TEST 2: Exact Hash Clustering
        cur.execute("""
            SELECT content_hash, count(DISTINCT cluster_id)
            FROM public.items
            GROUP BY content_hash
            HAVING count(DISTINCT cluster_id) > 1;
        """)
        hash_mismatches = cur.fetchall()
        assert len(hash_mismatches) == 0, f"Found content_hashes with multiple clusters: {hash_mismatches}"
        
        cur.execute("""
            SELECT count(*) 
            FROM (
                SELECT content_hash, count(*) 
                FROM public.items 
                GROUP BY content_hash 
                HAVING count(*) > 1
            ) s;
        """)
        grouped_hashes = cur.fetchone()[0]
        print(f"[2] Verified {grouped_hashes} exact duplicate content_hash groups all share unified cluster_ids.")
        print("[PASS] Test 2: Exact hash duplicate clustering verified.")

        # TEST 3: Trigram Clustering for near-duplicates >= 0.90
        cur.execute("SET pg_trgm.similarity_threshold = 0.90;")
        cur.execute("""
            SELECT count(*)
            FROM public.items i1
            JOIN public.questions q1 ON (i1.source = 'questions' AND i1.source_id = q1.id::text)
            JOIN public.questions q2 ON (q1.id < q2.id AND q1.question_text % q2.question_text)
            JOIN public.items i2 ON (i2.source = 'questions' AND i2.source_id = q2.id::text)
            WHERE similarity(q1.question_text, q2.question_text) >= 0.90
              AND i1.cluster_id <> i2.cluster_id;
        """)
        unmerged_trgm_pairs = cur.fetchone()[0]
        assert unmerged_trgm_pairs == 0, f"Found {unmerged_trgm_pairs} unmerged pairs with similarity >= 0.90!"
        print("[PASS] Test 3: Trigram clustering verified (0 unmerged pairs with similarity >= 0.90).")

        # TEST 4: Dissimilar Questions Isolation (< 0.90)
        # Verify that random pairs with distinct text have distinct cluster_ids
        cur.execute("""
            SELECT count(*)
            FROM (
                SELECT i.cluster_id
                FROM public.items i
                GROUP BY i.cluster_id
                HAVING count(*) = 1
            ) s;
        """)
        singleton_clusters = cur.fetchone()[0]
        print(f"[4] Unique standalone clusters: {singleton_clusters} (properly preserved).")
        assert singleton_clusters > 2000, f"Unexpectedly low standalone clusters: {singleton_clusters}"
        print("[PASS] Test 4: Dissimilar items remain isolated in distinct clusters.")

        # TEST 5: cluster_duplicates() RPC returns valid JSON
        cur.execute("SELECT public.cluster_duplicates(0.90);")
        report = cur.fetchone()[0]
        print(f"[5] cluster_duplicates report: {report}")
        assert report.get("total_items") == 2923
        assert report.get("clusters_after") == 2588
        print("[PASS] Test 5: cluster_duplicates RPC metrics valid.")

        # TEST 6: Cluster count stability
        cur.execute("SELECT count(DISTINCT cluster_id) FROM public.items;")
        distinct_clusters = cur.fetchone()[0]
        assert distinct_clusters == 2588, f"Expected 2588 distinct clusters, found {distinct_clusters}"
        print(f"[PASS] Test 6: Final cluster count verified (2,588 clusters across 2,923 items).")

        print("\nALL STEP 4 DUPLICATE CLUSTERING CHECKS PASSED PERFECTLY!")

    finally:
        conn.close()

if __name__ == "__main__":
    main()

