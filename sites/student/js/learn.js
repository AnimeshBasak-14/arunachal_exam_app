import { json, esc, shuffle, daySeed, TOPICS, topicLabel, photoHtml, toast, $, $$ } from './util.js';
import { store } from './store.js';
import { riseIn, showChosen } from './motion.js';

// The Learn player: one card at a time. Quiz cards check your answer, flip
// cards hide the answer, fact cards are read. Wrong answers come back five
// cards later.
const norm = (t) => String(t ?? '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
const answerOf = (c) => (c.k === 'quiz' ? c.o[c.a] : c.b);
/** The fact a card is about: its chapter plus its answer. Reverse questions share it. */
const factOf = (c) => `${c.id.split('.')[0]}|${norm(answerOf(c))}`;

/** One card per identical question, preferring the multiple-choice version. */
export function dedupe(cards) {
  const seen = new Map();
  for (const c of cards) {
    const k = norm(c.p);
    const old = seen.get(k);
    if (!old || (old.k !== 'quiz' && c.k === 'quiz')) seen.set(k, c);
  }
  const keep = new Set(seen.values());
  return cards.filter((c) => keep.has(c));
}

/** Reorders so cards about the same fact are not close together. */
export function spread(cards, gap = 12) {
  const rest = [...cards];
  const out = [];
  while (rest.length) {
    const recent = new Set(out.slice(-gap).map(factOf));
    let i = rest.findIndex((c) => c.k === 'fact' || !recent.has(factOf(c)));
    if (i < 0) i = 0;
    out.push(rest.splice(i, 1)[0]);
  }
  return out;
}

export async function learn(root, q) {
  const [deck, chapters] = await Promise.all([json('data/deck.json'), json('data/chapters.json')]);
  const topic = q.topic || '';
  const chapter = q.chapter || '';
  const savedOnly = q.saved === '1';
  const chapterInfo = chapters.find((c) => c.id === chapter);
  const known = new Set(store.get().known);
  const saved = new Set(store.get().saved);

  let pool = deck;
  if (chapter) pool = pool.filter((c) => c.id.startsWith(chapter + '.') && c.k !== 'fact');
  else if (savedOnly) pool = pool.filter((c) => saved.has(c.id));
  else if (topic) pool = pool.filter((c) => c.t === topic);
  // Cards you have not got right yet come first.
  const mixed = spread(dedupe(shuffle(pool, daySeed())));
  let feed = [...mixed.filter((c) => !known.has(c.id)), ...mixed.filter((c) => known.has(c.id))];
  let i = 0;
  let answered = false;
  let flipped = false;
  let done = 0;

  const title = chapterInfo ? chapterInfo.title : savedOnly ? 'Saved cards' : topic ? topicLabel(topic) : 'All topics';
  const chip = (href, label, on) => `<a class="chip" ${on ? 'aria-pressed="true"' : ''} href="${href}">${label}</a>`;

  // The frame is drawn once. Only the card and the numbers change after that.
  root.innerHTML = `<div class="player">
      <div class="row between"><div><span class="eyebrow">Learn</span><h1 class="small">${esc(title)}</h1>${chapterInfo ? '<p class="muted" style="margin:0">Practising this article only</p>' : ''}</div>
        <span class="xp muted" id="xp"></span></div>
      ${chapterInfo || savedOnly ? `<p style="margin:10px 0 0"><a href="${chapterInfo ? '#/read/' + chapter : '#/progress'}">← Back</a></p>` : `<div class="chips" id="topics" style="margin:14px -4px">${chip('#/learn', 'All', !topic)}${TOPICS.map(([k, l]) => chip('#/learn?topic=' + k, l, topic === k)).join('')}</div>`}
      <div class="bar" style="margin:16px 0"><i id="done" style="width:0"></i></div>
      <div id="card"></div></div>`;
  requestAnimationFrame(() => showChosen($('#topics', root)));

  function shell(inner) {
    const s = store.get();
    $('#xp', root).textContent = `${s.daily.xp} / ${s.goal} XP today`;
    $('#done', root).style.width = `${feed.length ? Math.round((done / feed.length) * 100) : 0}%`;
    const card = $('#card', root);
    card.innerHTML = inner;
    riseIn(card);
  }

  function draw() {
    answered = false; flipped = false;
    if (!feed.length) { shell('<div class="card"><h2>Nothing here yet</h2><p class="muted">There are no cards for this choice.</p><a class="btn primary" href="#/learn">Practise everything</a></div>'); return; }
    if (i >= feed.length) {
      shell(`<div class="card tint"><h2>Round complete</h2><p>You went through ${feed.length} cards.</p><div class="row"><a class="btn primary" href="#/learn${location.hash.includes('?') ? location.hash.slice(location.hash.indexOf('?')) : ''}" id="again">Go again</a><a class="btn" href="#/progress">See progress</a></div></div>`);
      $('#again', root).addEventListener('click', () => { i = 0; done = 0; feed = spread(shuffle(feed, Date.now())); setTimeout(draw, 0); });
      return;
    }
    const c = feed[i];
    const isSaved = store.get().saved.includes(c.id);
    const head = `<div class="row between"><span class="pill">${esc(topicLabel(c.t))}</span><span class="eyebrow">${esc(c.e)}</span></div>`;
    let body = '';
    if (c.k === 'quiz') {
      body = `${head}<div class="prompt">${esc(c.p)}</div>
        <div id="opts">${c.o.map((o, n) => `<button class="option" data-n="${n}"><kbd>${n + 1}</kbd><span>${esc(o)}</span></button>`).join('')}</div>`;
    } else if (c.k === 'flip') {
      body = `${head}<div style="height:14px"></div><button class="flip" id="flip" aria-live="polite"><span class="big">${esc(c.p)}</span><span class="muted">Tap to reveal</span></button>`;
    } else {
      body = `${head}<div class="prompt">${esc(c.p)}</div>
        ${c.b ? `<p>${esc(c.b).replaceAll('\n', '<br>')}</p>` : ''}
        ${c.g ? `<div class="notice" style="margin-bottom:8px">✓ ${esc(c.g)}</div><div class="notice warn">✗ ${esc(c.w)}</div>` : ''}`;
    }
    shell(`${body}<div id="after"></div>
      <div class="row between" style="margin-top:18px">
        <button class="btn" id="save" aria-pressed="${isSaved}">${isSaved ? 'Saved' : 'Save'}</button>
        <button class="btn primary" id="next">${c.k === 'fact' ? 'Next' : 'Skip'}</button>
      </div>`);
    if (c.k === 'fact') { $('#after', root).innerHTML = photoHtml(c.img); }
    $('#save', root).addEventListener('click', (e) => { const on = store.toggleSaved(c.id); e.currentTarget.textContent = on ? 'Saved' : 'Save'; e.currentTarget.setAttribute('aria-pressed', on); toast(on ? 'Saved for later' : 'Removed from saved'); });
    $('#next', root).addEventListener('click', () => { if (c.k === 'fact' && !answered) reward(2); advance(); });
    $$('.option', root).forEach((b) => b.addEventListener('click', () => pick(+b.dataset.n)));
    $('#flip', root)?.addEventListener('click', toggleFlip);
  }

  function reward(xp) {
    const hit = store.addXp(xp);
    $('#xp', root).textContent = `${store.get().daily.xp} / ${store.get().goal} XP today`;
    if (hit) toast('Daily goal reached');
    answered = true;
  }
  function advance() { done++; i++; draw(); }

  function pick(n) {
    if (answered) return;
    const c = feed[i];
    const ok = n === c.a;
    $$('.option', root).forEach((b, k) => { b.disabled = true; b.classList.add(k === c.a ? 'right' : k === n ? 'wrong' : 'dim'); });
    store.answer(c, ok);
    reward(ok ? 10 : 0);
    if (!ok) feed.splice(Math.min(i + 5, feed.length), 0, c);
    $('#after', root).innerHTML = `<p class="verdict ${ok ? 'ok' : 'no'}">${ok ? 'Correct · +10 XP' : 'Not quite. The answer is ' + esc(c.o[c.a])}</p>${c.x ? `<p class="explain">${esc(c.x)}</p>` : ''}${photoHtml(c.img)}`;
    riseIn($('#after', root));
    const next = $('#next', root); next.textContent = 'Next'; next.focus({ preventScroll: true });
  }

  function toggleFlip() {
    const c = feed[i];
    const b = $('#flip', root);
    flipped = !flipped;
    b.classList.toggle('back', flipped);
    b.innerHTML = flipped
      ? `<span class="big">${esc(c.b)}</span><span class="muted">${esc(c.p)}<br>Tap to see the question again</span>`
      : `<span class="big">${esc(c.p)}</span><span class="muted">Tap to reveal</span>`;
    riseIn(b);
    const after = $('#after', root);
    if (flipped && !answered) {
      after.innerHTML = `<div class="row" style="margin-top:16px"><button class="btn" style="flex:1" id="no">Didn't know</button><button class="btn primary" style="flex:1" id="yes">Knew it</button></div>${photoHtml(c.img)}`;
      const grade = (ok) => { store.answer(c, ok); reward(ok ? 6 : 1); if (!ok) feed.splice(Math.min(i + 5, feed.length), 0, c); advance(); };
      $('#no', root).addEventListener('click', () => grade(false));
      $('#yes', root).addEventListener('click', () => grade(true));
    }
  }

  function keys(e) {
    if (e.target.closest('input,select,textarea') || e.metaKey || e.ctrlKey) return;
    const c = feed[i];
    if (!c) return;
    if (c.k === 'quiz' && /^[1-4]$/.test(e.key)) pick(+e.key - 1);
    else if (e.key === 'ArrowRight' || (e.key === 'Enter' && c.k === 'fact')) { if (c.k === 'fact' && !answered) reward(2); advance(); }
    else if (c.k === 'flip' && (e.key === ' ' || e.key === 'Enter') && !e.target.closest('button')) { e.preventDefault(); toggleFlip(); }
  }
  addEventListener('keydown', keys);
  draw();
  return () => removeEventListener('keydown', keys);
}
