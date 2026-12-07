import os
import psycopg2

DB_HOST = os.getenv("SUPABASE_DB_HOST", "aws-0-ap-northeast-1.pooler.supabase.com")
DB_PORT = int(os.getenv("SUPABASE_DB_PORT", "6543"))
DB_USER = os.getenv("SUPABASE_DB_USER", "postgres.fllopztywwblbucvaths")
DB_PASS = os.getenv("SUPABASE_DB_PASS", "fT.C/4j#73/6XUG")
DB_NAME = os.getenv("SUPABASE_DB_NAME", "postgres")

sql_path = os.path.join(os.path.dirname(__file__), "..", "supabase", "migrations", "013_duplicate_clustering.sql")
with open(sql_path, "r", encoding="utf-8") as f:
    sql = f.read()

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

print("Applying migration 013_duplicate_clustering.sql...")
cur.execute(sql)
print("Migration 013 applied successfully!")
conn.close()

