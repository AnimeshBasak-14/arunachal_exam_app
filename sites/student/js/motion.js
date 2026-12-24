// The app's movement speeds. Everything here does nothing when the device asks for less motion.
import { esc } from './util.js';
export const calm = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
const EASE = 'cubic-bezier(.215,.61,.355,1)';

/** Fades a new page in. */
export const fadeIn = (el) => { if (!calm()) el.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 160, easing: EASE }); };
/** Brings in a new card or question. */
export const riseIn = (el) => { if (!calm()) el.animate([{ opacity: 0, transform: 'translateY(10px)' }, { opacity: 1, transform: 'none' }], { duration: 240, easing: EASE }); };

/** Moves a sideways strip so the chosen chip can be seen. */
export function showChosen(strip) {
  const on = strip?.querySelector('[aria-pressed="true"]');
  if (on) strip.scrollTo({ left: on.offsetLeft - strip.offsetLeft - (strip.clientWidth - on.offsetWidth) / 2, behavior: 'auto' });
}

/** The shape of a page while it loads. CSS shows it only after a short wait. */
export const skeleton = (rows = 5) => `<div class="loading" role="status" aria-label="Loading"><i class="sk sk-title"></i><i class="sk sk-line"></i>${'<div class="sk-row"><i class="sk"></i><i class="sk"></i></div>'.repeat(rows)}</div>`;

/** A rounded question box. Resolves true only when the person says yes. */
export function ask(root, title, text, yes, no = 'Cancel') {
  const box = document.createElement('dialog');
  box.className = 'ask';
  box.setAttribute('aria-labelledby', 'ask-title');
  box.innerHTML = `<form method="dialog"><h2 id="ask-title">${esc(title)}</h2><p class="muted">${esc(text)}</p><div class="row end"><button class="btn quiet" value="no">${esc(no)}</button><button class="btn primary" value="yes" autofocus>${esc(yes)}</button></div></form>`;
  root.append(box);
  box.addEventListener('click', (e) => { if (e.target === box) box.close('no'); });
  return new Promise((done) => {
    box.addEventListener('close', () => { box.remove(); done(box.returnValue === 'yes'); });
    box.showModal();
  });
}
