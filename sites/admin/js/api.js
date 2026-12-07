// Supabase access for the admin portal. Signs in with email and password (Supabase Auth),
// then checks the account is listed as an admin. No secrets live in this file: the key
// below is the public one the app already ships with, and every write is checked on the
// server by row-level security against public.admin_users.
export const SUPABASE_URL = 'https://fllopztywwblbucvaths.supabase.co';
const PUBLISHABLE_KEY = 'sb_publishable_y68QKKHxBTZxBP3Sf1X7tw_zfFnXX8M';
const STORE = 'dawnlit.admin';

let sess = null;
try { sess = JSON.parse(sessionStorage.getItem(STORE) || 'null'); } catch { /* private mode */ }
const save = () => { try { sess ? sessionStorage.setItem(STORE, JSON.stringify(sess)) : sessionStorage.removeItem(STORE); } catch { /* ignore */ } };

export const session = {
  get signedIn() { return !!sess; },
  get email() { return sess?.email || ''; },
};

async function authCall(grant, body) {
  const r = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=${grant}`, {
    method: 'POST', headers: { apikey: PUBLISHABLE_KEY, 'Content-Type': 'application/json' }, body: JSON.stringify(body),
  });
  if (!r.ok) throw new Error('Sign-in failed. Check the email and password.');
  return r.json();
}

async function isAdmin(token) {
  const r = await fetch(`${SUPABASE_URL}/rest/v1/rpc/is_admin`, {
    method: 'POST', headers: { apikey: PUBLISHABLE_KEY, Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' }, body: '{}',
  });
  return r.ok && (await r.text()).trim() === 'true';
}

export async function signIn(email, password) {
  let d;
  try { d = await authCall('password', { email: email.trim(), password }); }
  catch (e) { if (e instanceof TypeError) throw new Error('Cannot reach the server. Check your connection, or the Supabase project may be paused.'); throw e; }
  if (!(await isAdmin(d.access_token))) throw new Error('This account is not an admin.');
  sess = { email: email.trim(), access: d.access_token, refresh: d.refresh_token, exp: Date.now() + (d.expires_in - 60) * 1000 };
  save();
}

export function signOut() { sess = null; save(); }

async function token() {
  if (!sess) throw new Error('Signed out');
  if (Date.now() > sess.exp) {
    try {
      const d = await authCall('refresh_token', { refresh_token: sess.refresh });
      sess = { ...sess, access: d.access_token, refresh: d.refresh_token, exp: Date.now() + (d.expires_in - 60) * 1000 };
      save();
    } catch { signOut(); location.reload(); throw new Error('Session expired'); }
  }
  return sess.access;
}

/** One REST call. Returns { data, count } where count is the total rows when asked for. */
export async function api(path, { method = 'GET', body, count = false, range, prefer = [] } = {}) {
  const headers = { apikey: PUBLISHABLE_KEY, Authorization: `Bearer ${await token()}` };
  const pref = [...prefer];
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (count) pref.push('count=exact');
  if (method !== 'GET' && !pref.some((p) => p.startsWith('return='))) pref.push('return=representation');
  if (pref.length) headers.Prefer = pref.join(',');
  if (range) headers.Range = `${range[0]}-${range[1]}`;
  const r = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await r.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch { data = text; }
  if (!r.ok) {
    const msg = (data && (data.message || data.error_description || data.hint)) || `Request failed (${r.status})`;
    throw new Error(msg);
  }
  const cr = r.headers.get('Content-Range');
  return { data, count: cr && cr.includes('/') ? Number(cr.split('/')[1]) : null };
}

/** Reads every row of a query in pages of 1000. */
export async function all(path) {
  const rows = [];
  for (let from = 0; ; from += 1000) {
    const { data } = await api(path, { range: [from, from + 999] });
    rows.push(...data);
    if (data.length < 1000) break;
  }
  return rows;
}
