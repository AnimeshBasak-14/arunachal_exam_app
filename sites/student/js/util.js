// Small helpers shared by every view.
export const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

let toastTimer;
export function toast(msg) {
  document.querySelector('.toast')?.remove();
  const t = Object.assign(document.createElement('div'), { className: 'toast', textContent: msg, role: 'status' });
  document.body.append(t);
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.remove(), 2200);
}

/** A seeded shuffle, so a day's feed is stable but different from yesterday's. */
export function shuffle(list, seed) {
  const a = [...list];
  let s = seed >>> 0 || 1;
  const rnd = () => ((s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 4294967296);
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
export const dayKey = (d = new Date()) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
export const daySeed = () => Number(dayKey().replaceAll('-', ''));

const cache = {};
export async function json(path) {
  cache[path] ??= fetch(path).then((r) => { if (!r.ok) throw new Error(`${path}: ${r.status}`); return r.json(); });
  return cache[path];
}

export const TOPICS = [
  ['arunachal', 'Arunachal'], ['polity', 'Polity'], ['history', 'History'], ['geography', 'Geography'],
  ['economy', 'Economy'], ['environment', 'Environment'], ['science', 'Science'], ['grammar', 'Grammar'], ['vocab', 'Vocabulary'],
];
export const CHEVRON = '<svg class="go" viewBox="0 0 24 24" aria-hidden="true"><path d="M9 5l7 7-7 7"/></svg>';
export const topicLabel = (t) => TOPICS.find((x) => x[0] === t)?.[1] ?? t;

export function photoHtml(img) {
  if (!img) return '';
  const link = img.page ? `<a href="${esc(img.page)}" target="_blank" rel="noopener">source</a>` : '';
  return `<figure class="photo"><img src="${esc(img.url)}" alt="${esc(img.caption)}" loading="lazy" decoding="async"><figcaption>${esc(img.caption)} · ${esc(img.credit)} ${link}</figcaption></figure>`;
}
