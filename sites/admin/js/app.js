import { $, $$, esc } from './util.js';
import { session, signIn, signOut } from './api.js';
import { dashboard } from './dashboard.js';
import { questions } from './questions.js';
import { papers } from './papers.js';
import { flags } from './flags.js';
import { importer } from './import.js';
import { duplicates } from './duplicates.js';

const ICONS = {
  home: '<path d="M3 11l9-8 9 8M5 10v10h14V10"/>',
  q: '<rect x="4" y="3" width="16" height="18" rx="3"/><path d="M8 8h8M8 12h8M8 16h4"/>',
  paper: '<path d="M9 3h6l1 2h3v16H5V5h3zM9 12l2 2 4-4"/>',
  flag: '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
  up: '<path d="M12 16V4M7 9l5-5 5 5M4 20h16"/>',
  dup: '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V6a2 2 0 00-2-2H6a2 2 0 00-2 2v8a2 2 0 002 2h2"/>',
};
const NAV = [['#/', 'Overview', 'home'], ['#/questions', 'Questions', 'q'], ['#/papers', 'Papers', 'paper'], ['#/flags', 'Flags', 'flag'], ['#/import', 'Import', 'up'], ['#/duplicates', 'Duplicates', 'dup']];
const link = ([href, label, icon]) => `<a href="${href}" data-nav="${href}"><svg viewBox="0 0 24 24" aria-hidden="true">${ICONS[icon]}</svg><span>${label}</span></a>`;
$('#nav-side').innerHTML = NAV.map(link).join('');
$('#nav-tabs').innerHTML = NAV.filter((n) => n[1] !== 'Overview').map(link).join('');

const routes = [[/^\/?$/, dashboard], [/^\/questions$/, questions], [/^\/papers$/, papers], [/^\/flags$/, flags], [/^\/import$/, importer], [/^\/duplicates$/, duplicates]];
let cleanup;

async function render() {
  if (!session.signedIn) return;
  const raw = location.hash.slice(1) || '/';
  const [path, qs = ''] = raw.split('?');
  const query = Object.fromEntries(new URLSearchParams(qs));
  cleanup?.(); cleanup = null;
  const base = '#/' + (path.split('/')[1] || '');
  $$('[data-nav]').forEach((a) => (a.dataset.nav === base ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current')));
  const view = $('#view');
  const hit = routes.find(([re]) => re.test(path));
  if (!hit) { view.innerHTML = '<h1>Page not found</h1><p><a href="#/">Back to overview</a></p>'; return; }
  view.innerHTML = '<p class="muted">Loading…</p>';
  try { cleanup = await hit[1](view, query); }
  catch (e) {
    console.error(e);
    const offline = e instanceof TypeError;
    view.innerHTML = `<h1>Something went wrong</h1><div class="notice warn">${esc(offline ? 'Cannot reach the database. If the Supabase project is paused, restore it from the Supabase dashboard.' : e.message)}</div><p style="margin-top:14px"><button class="btn" onclick="location.reload()">Try again</button></p>`;
  }
  scrollTo(0, 0);
}

function showLogin(message = '') {
  $('#shell').hidden = true;
  const el = $('#login');
  el.hidden = false;
  el.className = 'login';
  el.innerHTML = `<form id="f" novalidate><a class="brand" href="#/"><i>D</i>Dawnlit Admin</a>
    <p class="muted" style="margin-top:0">Sign in with your admin account.</p>
    <label class="field"><span>Email</span><input class="in" type="email" name="email" autocomplete="username" required></label>
    <label class="field"><span>Password</span><input class="in" type="password" name="password" autocomplete="current-password" required></label>
    <p class="err" id="err" role="alert">${esc(message)}</p>
    <button class="btn primary" style="width:100%" id="login-go">Sign in</button></form>`;
  $('#f').addEventListener('submit', async (e) => {
    e.preventDefault();
    const f = e.currentTarget;
    const go = $("#login-go");
    if (!f.email.value || !f.password.value) { $('#err').textContent = 'Enter your email and password.'; return; }
    go.disabled = true; go.textContent = 'Signing in…'; $('#err').textContent = '';
    try { await signIn(f.email.value, f.password.value); start(); }
    catch (err) { $('#err').textContent = err.message; go.disabled = false; go.textContent = 'Sign in'; }
  });
}

function start() {
  $('#login').hidden = true;
  $('#shell').hidden = false;
  $('#who').textContent = session.email;
  render();
}

addEventListener('hashchange', render);
$$('[data-theme-toggle]').forEach((b) => b.addEventListener('click', () => {
  const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  document.documentElement.dataset.theme = next;
  try { localStorage.setItem('dawnlit.theme', next); } catch { /* ignore */ }
}));
$$('[data-signout]').forEach((b) => b.addEventListener('click', () => { signOut(); showLogin(); }));

if (session.signedIn) start(); else showLogin();
