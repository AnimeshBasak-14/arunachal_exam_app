export const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

let toastTimer;
export function toast(msg) {
  document.querySelector('.toast')?.remove();
  const t = Object.assign(document.createElement('div'), { className: 'toast', textContent: msg, role: 'status' });
  document.body.append(t);
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.remove(), 2600);
}

export const STATUSES = ['unreviewed', 'approved', 'flagged', 'needs_ocr_rerun'];
export const FLAG_REASONS = ['Wrong answer key', 'Option wrong or missing', 'Typo in question', 'Needs diagram or image', 'Duplicate question', 'Outdated fact', 'Other'];
export const badge = (s) => `<span class="badge ${esc(s || 'unreviewed')}">${esc((s || 'unreviewed').replaceAll('_', ' '))}</span>`;

/** A normalised key for comparing question text: letters and digits only, lower case. */
export const normText = (s) => String(s ?? '').toLowerCase().replace(/[^a-z0-9ऀ-ॿ]+/g, ' ').trim();

/** Shows a modal. `build(box, close)` fills it. Returns close(). */
export function modal(build) {
  const root = $('#modal-root');
  const back = document.createElement('div');
  back.className = 'modal-back';
  back.innerHTML = '<div class="modal" role="dialog" aria-modal="true"></div>';
  const box = back.firstElementChild;
  const close = () => { back.remove(); removeEventListener('keydown', onKey); };
  const onKey = (e) => { if (e.key === 'Escape') close(); };
  back.addEventListener('mousedown', (e) => { if (e.target === back) close(); });
  addEventListener('keydown', onKey);
  root.append(back);
  build(box, close);
  box.querySelector('input,textarea,select,button')?.focus();
  return close;
}
