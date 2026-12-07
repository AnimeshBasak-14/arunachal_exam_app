// The public Supabase address and publishable (anon) key, the same ones the app ships with.
// Row-level security decides what this key may read; it can never write questions.
export const SUPABASE_URL = 'https://fllopztywwblbucvaths.supabase.co';
export const SUPABASE_KEY = 'sb_publishable_y68QKKHxBTZxBP3Sf1X7tw_zfFnXX8M';

export async function rest(path, { timeout = 12000 } = {}) {
  const ctl = new AbortController();
  const t = setTimeout(() => ctl.abort(), timeout);
  try {
    const r = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
      headers: { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` },
      signal: ctl.signal,
    });
    if (!r.ok) throw new Error(`The question bank answered ${r.status}`);
    return await r.json();
  } finally {
    clearTimeout(t);
  }
}
