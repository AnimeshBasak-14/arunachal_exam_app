import { $, $$, esc } from './util.js';
import { calm, fadeIn, skeleton } from './motion.js';
import { home } from './home.js';
import { learn } from './learn.js';
import { articles, article } from './articles.js';
import { mapView } from './map.js';
import { exams, examStart } from './exam.js';
import { progress } from './progress.js';

const ICONS = {
  home: '<path d="M3 11l9-8 9 8M5 10v10h14V10"/>',
  learn: '<rect x="4" y="3" width="16" height="18" rx="3"/><path d="M8 8h8M8 12h8M8 16h4"/>',
  read: '<path d="M4 5a2 2 0 012-2h13v16H6a2 2 0 00-2 2zM4 21V5"/>',
  map: '<path d="M9 4L3 6v14l6-2 6 2 6-2V4l-6 2zM9 4v14M15 6v14"/>',
  exam: '<path d="M9 3h6l1 2h3v16H5V5h3zM9 12l2 2 4-4"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/>',
};
const NAV = [
  ['#/', 'Home', 'home'], ['#/learn', 'Learn', 'learn'], ['#/read', 'Articles', 'read'],
  ['#/map', 'Map', 'map'], ['#/exams', 'Papers', 'exam'], ['#/progress', 'Progress', 'chart'],
];
const link = ([href, label, icon]) => `<a href="${href}" data-nav="${href}"><svg viewBox="0 0 24 24" aria-hidden="true">${ICONS[icon]}</svg><span>${label}</span></a>`;
$('#nav-side').innerHTML = '<i class="glide"></i>' + NAV.map(link).join('');
$('#nav-tabs').innerHTML = NAV.map(link).join('');

const routes = [
  [/^\/?$/, home], [/^\/learn$/, learn], [/^\/read$/, articles], [/^\/read\/(\w+)$/, article],
  [/^\/map$/, mapView], [/^\/exams$/, exams], [/^\/exam\/([\w-]+)$/, examStart], [/^\/progress$/, progress],
];
let cleanup;
let visit = 0;
// Where each page was scrolled to, so the browser's Back returns to the same spot.
const spots = {};
let followed = false;
let settled = true;
addEventListener('click', (e) => { if (e.target.closest?.('a[href^="#"]')) followed = true; }, true);
addEventListener('scroll', () => { if (settled) spots[location.hash] = scrollY; }, { passive: true });
history.scrollRestoration = 'manual';

async function render() {
  const mine = ++visit;
  const back = !followed;
  followed = false;
  settled = false;
  const raw = location.hash.slice(1) || '/';
  const [path, qs = ''] = raw.split('?');
  const query = Object.fromEntries(new URLSearchParams(qs));
  cleanup?.(); cleanup = null;
  // Every visit gets its own element, so a slow page can't write over a newer one.
  const view = Object.assign(document.createElement('div'), { className: 'page', id: 'view' });
  let handler, args = [];
  for (const [re, fn] of routes) { const m = path.match(re); if (m) { handler = fn; args = m.slice(1); break; } }
  let base = '#/' + (path.split('/')[1] || '');
  if (base === '#/exam') base = '#/exams';
  $$('[data-nav]').forEach((a) => {
    if (a.dataset.nav === base) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
  });
  glide();
  view.innerHTML = skeleton();
  $('#view').replaceWith(view);
  scrollTo(0, 0);
  try {
    if (!handler) view.innerHTML = '<h1>Page not found</h1><p><a class="btn" href="#/">Back to home</a></p>';
    const done = await handler?.(view, ...args, query);
    if (mine !== visit) { done?.(); return; }
    cleanup = done;
  } catch (e) {
    if (mine !== visit) return;
    console.error(e);
    view.innerHTML = `<h1>Something went wrong</h1><p class="muted">${esc(e.message)}</p><p><a class="btn" href="#/">Back to home</a></p>`;
  }
  fadeIn(view);
  if (back) scrollTo(0, spots[location.hash] ?? 0);
  settled = true;
  $('#main').focus({ preventScroll: true });
}

/** Slides the sidebar highlight to the current page. */
function glide() {
  const on = $('#nav-side [aria-current]');
  const mark = $('#nav-side .glide');
  mark.style.opacity = on ? 1 : 0;
  if (on) { mark.style.transform = `translateY(${on.offsetTop}px)`; mark.style.height = `${on.offsetHeight}px`; }
}
addEventListener('resize', glide);
document.fonts?.ready.then(glide);

// Pictures fade in, and say so when they can't load. Neither event bubbles, so listen on the way down.
addEventListener('load', (e) => { if (e.target.tagName === 'IMG') e.target.classList.add('in'); }, true);
addEventListener('error', (e) => {
  const img = e.target;
  if (img.tagName !== 'IMG' || img.closest('.leaflet-container')) return;
  img.replaceWith(Object.assign(document.createElement('div'), { className: 'no-img', textContent: 'Image unavailable offline' }));
}, true);
addEventListener('hashchange', render);

$$('[data-theme-toggle]').forEach((b) => b.addEventListener('click', () => {
  const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  const swap = () => { document.documentElement.dataset.theme = next; };
  if (document.startViewTransition && !calm()) document.startViewTransition(swap); else swap();
  try { localStorage.setItem('dawnlit.theme', next); } catch { /* ignore */ }
}));
render();
