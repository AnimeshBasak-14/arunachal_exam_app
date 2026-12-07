import { esc, $, $$, toast } from './util.js';
import { store } from './store.js';
import { rest } from './config.js';

const MARKS = 2;
const NEGATIVE = 0.5;
const MINUTES = 120;
const OFFLINE = `<div class="notice warn"><b>The question bank can't be reached right now.</b><br>Papers and mocks come from our online question bank. Check your connection and try again. Articles, the map and card practice still work offline.</div>`;

/** Turns a question row into what the page needs. Mirrors the app's own parsing. */
function shape(r) {
  const opts = [];
  (Array.isArray(r.options) ? r.options : []).forEach((o, i) => {
    const key = String(typeof o === 'object' && o ? o.key ?? o.id ?? String.fromCharCode(97 + i) : String.fromCharCode(97 + i)).toLowerCase();
    const text = String(typeof o === 'object' && o ? o.text ?? o.value ?? '' : o ?? '').trim();
    if (text && !/^Option\s+[A-D]$/i.test(text)) opts.push({ key, text, image: o && o.image });
  });
  const raw = String(r.correct_option ?? r.correct_answer ?? '').toLowerCase().replace(/[^a-d]/g, '');
  const g = r.question_groups;
  const passage = g ? [g.title, g.passage_text].filter(Boolean).join('\n\n') : '';
  return {
    id: r.id,
    n: r.order_index ?? r.question_number ?? 0,
    text: String(r.question_text ?? ''),
    opts,
    right: raw ? opts.findIndex((o, i) => o.key === raw[0] || (!o.key && i === raw.charCodeAt(0) - 97)) : -1,
    passage,
    direction: g?.direction_text || g?.instructions || r.direction_text || '',
    image: r.image_url || r.question_image_url || g?.passage_image_url || g?.image_url || '',
    why: r.solution || r.explanation || '',
    subject: r.subject || '',
  };
}

export async function exams(root, query = {}) {
  let tests;
  try {
    tests = await rest('tests?select=*,questions(count)&order=year.desc,created_at.desc');
  } catch (e) {
    root.innerHTML = `<h1>Papers and mocks</h1>${OFFLINE}<p class="muted" style="margin-top:12px">${esc(e.name === 'AbortError' ? 'The request timed out.' : e.message)}</p><p><button class="btn" id="retry">Try again</button></p>`;
    $('#retry', root).addEventListener('click', () => exams(root, query));
    return;
  }
  const codes = [...new Set(tests.map((t) => t.exam_code).filter(Boolean))].sort();
  let code = query.exam || '';
  let term = '';
  root.innerHTML = `<h1>Papers and mocks</h1><p class="muted">Timed practice with the same marking as the exam: ${MARKS} marks right, −${NEGATIVE} for a wrong answer.</p>
    <div class="chips" id="codes" style="margin-bottom:12px"><button class="chip" data-c="" aria-pressed="${!code}">All</button>${codes.map((c) => `<button class="chip" data-c="${esc(c)}" aria-pressed="${code === c}">${esc(c)}</button>`).join('')}</div>
    <input id="q" type="search" placeholder="Search papers" aria-label="Search papers" style="width:100%;max-width:340px;min-height:44px;padding:0 14px;margin-bottom:14px;border-radius:12px;border:1px solid var(--hairline);background:var(--surface-solid)">
    <div class="grid" id="list"></div>`;
  const draw = () => {
    const shown = tests.filter((t) => (!code || t.exam_code === code) && (!term || `${t.title} ${t.exam_code} ${t.year}`.toLowerCase().includes(term)));
    $('#list', root).innerHTML = shown.map((t) => {
      const n = t.questions?.[0]?.count ?? 0;
      return `<a class="list-item" href="#/exam/${esc(t.id)}"><span><b>${esc(t.title || `${t.exam_code} ${t.year}`)}</b><br><span class="muted" style="font-size:.88rem">${esc(t.exam_code || '')} · ${esc(t.year || '')} · ${esc(t.paper_type || '')}${n ? ` · ${n} questions` : ''}</span></span><span class="pill">Start</span></a>`;
    }).join('') || '<p class="muted">No papers match.</p>';
  };
  $('#codes', root).addEventListener('click', (e) => {
    const b = e.target.closest('[data-c]'); if (!b) return;
    code = b.dataset.c; $$('#codes .chip', root).forEach((x) => x.setAttribute('aria-pressed', x === b)); draw();
  });
  $('#q', root).addEventListener('input', (e) => { term = e.target.value.trim().toLowerCase(); draw(); });
  draw();
}

export async function examStart(root, id) {
  root.innerHTML = '<p class="muted">Loading the paper…</p>';
  let test, qs;
  try {
    const eid = encodeURIComponent(id);
    [test] = await rest(`tests?select=*&id=eq.${eid}`);
    qs = (await rest(`questions?select=*,question_groups(*)&test_id=eq.${eid}&order=question_number`)).map(shape).filter((q) => q.opts.length > 1);
  } catch {
    root.innerHTML = `<p><a href="#/exams">← Papers</a></p>${OFFLINE}`;
    return;
  }
  if (!test || !qs.length) { root.innerHTML = '<p><a href="#/exams">← Papers</a></p><h1>Paper not found</h1><p class="muted">This paper has no questions yet.</p>'; return; }

  const mins = Number(test.duration_minutes) || MINUTES;
  const marksRight = Number(test.marks_per_correct) || MARKS;
  const marksWrong = Number(test.negative_marks ?? NEGATIVE);
  const total = mins * 60;
  const title = test.title || `${test.exam_code} ${test.year}`;
  let cur = 0;
  let left = total;
  let timer;
  const answers = new Array(qs.length).fill(-1);
  const marked = new Set();
  const keyed = qs.filter((q) => q.right >= 0).length;

  root.innerHTML = `<p><a href="#/exams">← Papers</a></p><div class="card tint" style="max-width:640px"><span class="eyebrow">${esc(test.exam_code || '')} ${esc(test.year || '')}</span><h1 style="font-size:1.8rem">${esc(title)}</h1>
    <ul class="facts"><li>${qs.length} questions</li><li>${mins} minutes</li><li>${marksRight} marks for a right answer, −${marksWrong} for a wrong one</li><li>Leave a question blank to skip it with no penalty</li></ul>
    ${keyed < qs.length ? `<p class="notice warn">${keyed ? `${keyed} of ${qs.length} questions have an official answer key. The rest can be attempted but are not scored.` : 'This paper has no official answer keys yet, so it can be attempted but not scored.'}</p>` : ''}
    <p><button class="btn primary" id="go">Start the paper</button></p></div>`;
  $('#go', root).addEventListener('click', run);

  function run() {
    timer = setInterval(() => { left--; const t = $('#timer', root); if (t) t.textContent = fmt(left); if (left <= 0) finish(true); }, 1000);
    draw();
  }
  const fmt = (s) => `${String(Math.floor(s / 3600)).padStart(2, '0')}:${String(Math.floor((s % 3600) / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;

  function draw() {
    const q = qs[cur];
    root.innerHTML = `<div class="row between" style="margin-bottom:14px"><b>${esc(title)}</b><span class="timer" id="timer">${fmt(left)}</span></div>
      <div class="exam-layout"><section aria-live="polite">
        ${q.direction ? `<div class="notice" style="margin-bottom:12px">${esc(q.direction)}</div>` : ''}
        ${q.passage ? `<div class="passage">${esc(q.passage)}</div>` : ''}
        ${q.image ? `<img src="${esc(q.image)}" alt="" style="max-width:100%;border-radius:12px;margin-bottom:12px">` : ''}
        <span class="eyebrow">Question ${cur + 1} of ${qs.length}${q.subject ? ' · ' + esc(q.subject) : ''}</span>
        <div class="qtext">${esc(q.text)}</div>
        <div>${q.opts.map((o, i) => `<button class="option ${answers[cur] === i ? 'wrong' : ''}" data-i="${i}" style="${answers[cur] === i ? 'border-color:var(--accent);background:var(--accent-soft)' : ''}"><kbd>${String.fromCharCode(65 + i)}</kbd><span>${esc(o.text)}</span></button>`).join('')}</div>
        <div class="row between" style="margin-top:16px">
          <span class="row"><button class="btn" id="prev" ${cur ? '' : 'disabled'}>Previous</button><button class="btn" id="clear" ${answers[cur] < 0 ? 'disabled' : ''}>Clear</button><button class="btn" id="mark" aria-pressed="${marked.has(cur)}">${marked.has(cur) ? 'Unmark' : 'Mark for review'}</button></span>
          <button class="btn primary" id="next">${cur === qs.length - 1 ? 'Review and submit' : 'Next'}</button>
        </div></section>
        <aside class="card solid"><b>Questions</b><p class="muted" style="font-size:.85rem;margin:2px 0 10px">${answers.filter((a) => a >= 0).length} of ${qs.length} answered</p>
          <div class="palette">${qs.map((_, i) => `<button class="${answers[i] >= 0 ? 'answered' : ''} ${marked.has(i) ? 'marked' : ''} ${i === cur ? 'current' : ''}" data-go="${i}" aria-label="Question ${i + 1}">${i + 1}</button>`).join('')}</div>
          <p style="margin-top:14px"><button class="btn" id="submit" style="width:100%">Submit paper</button></p></aside></div>`;
    $$('.option', root).forEach((b) => b.addEventListener('click', () => { answers[cur] = +b.dataset.i; draw(); }));
    $$('[data-go]', root).forEach((b) => b.addEventListener('click', () => { cur = +b.dataset.go; draw(); scrollTo(0, 0); }));
    $('#prev', root).addEventListener('click', () => { cur--; draw(); });
    $('#clear', root).addEventListener('click', () => { answers[cur] = -1; draw(); });
    $('#mark', root).addEventListener('click', () => { marked.has(cur) ? marked.delete(cur) : marked.add(cur); draw(); });
    $('#next', root).addEventListener('click', () => { if (cur < qs.length - 1) { cur++; draw(); scrollTo(0, 0); } else finish(false); });
    $('#submit', root).addEventListener('click', () => finish(false));
  }

  function finish(timeUp) {
    const open = answers.filter((a) => a < 0).length;
    if (!timeUp && open && !confirm(`${open} question${open === 1 ? ' is' : 's are'} unanswered. Submit anyway?`)) return;
    clearInterval(timer); timer = null;
    let ok = 0, bad = 0;
    qs.forEach((q, i) => { if (answers[i] < 0 || q.right < 0) return; answers[i] === q.right ? ok++ : bad++; });
    const score = ok * marksRight - bad * marksWrong;
    const max = qs.filter((q) => q.right >= 0).length * marksRight;
    store.addXp(ok * 4);
    result(ok, bad, score, max, timeUp);
  }

  function result(ok, bad, score, max, timeUp) {
    let show = 'all';
    const body = () => qs.map((q, i) => ({ q, i })).filter(({ q, i }) => show === 'all' || (show === 'wrong' && answers[i] >= 0 && answers[i] !== q.right) || (show === 'skipped' && answers[i] < 0))
      .map(({ q, i }) => `<article class="card solid" style="margin-bottom:12px"><span class="eyebrow">Question ${i + 1}</span>
        ${q.passage ? `<div class="passage">${esc(q.passage)}</div>` : ''}<div class="qtext">${esc(q.text)}</div>
        ${q.opts.map((o, k) => `<div class="option ${k === q.right ? 'right' : k === answers[i] ? 'wrong' : 'dim'}"><kbd>${String.fromCharCode(65 + k)}</kbd><span>${esc(o.text)}</span></div>`).join('')}
        <p class="verdict ${q.right < 0 || answers[i] < 0 ? '' : answers[i] === q.right ? 'ok' : 'no'}">${q.right < 0 ? (answers[i] < 0 ? 'Skipped · no answer key' : 'Not scored · no answer key') : answers[i] < 0 ? 'Skipped' : answers[i] === q.right ? 'Correct' : 'Wrong'}</p>
        ${q.why ? `<p class="explain">${esc(q.why)}</p>` : ''}</article>`).join('') || '<p class="muted">Nothing to show here.</p>';
    root.innerHTML = `<p><a href="#/exams">← Papers</a></p><h1>${esc(title)}</h1>${timeUp ? '<div class="notice warn" style="margin-bottom:12px">Time is up, so your paper was submitted.</div>' : ''}
      <div class="grid cols-3"><div class="card tint stat"><span class="eyebrow">Score</span><b>${score.toFixed(1)} / ${max}</b></div><div class="card stat"><span class="eyebrow">Right</span><b>${ok}</b></div><div class="card stat"><span class="eyebrow">Wrong</span><b>${bad}</b></div><div class="card stat"><span class="eyebrow">Skipped</span><b>${answers.filter((a) => a < 0).length}</b></div></div>${keyed < qs.length ? `<p class="muted" style="margin-top:12px">${qs.length - keyed} question${qs.length - keyed === 1 ? ' has' : 's have'} no official answer key and ${qs.length - keyed === 1 ? 'was' : 'were'} not scored.</p>` : ''}
      <p style="margin-top:20px"><a class="btn primary" href="#/exam/${esc(id)}" onclick="location.reload()">Try again</a></p>
      <h2 style="margin-top:28px">Review</h2><div class="chips" id="f" style="margin-bottom:14px">${['all', 'wrong', 'skipped'].map((f) => `<button class="chip" data-f="${f}" aria-pressed="${f === 'all'}">${f[0].toUpperCase() + f.slice(1)}</button>`).join('')}</div><div id="rev">${body()}</div>`;
    $('#f', root).addEventListener('click', (e) => { const b = e.target.closest('[data-f]'); if (!b) return; show = b.dataset.f; $$('#f .chip', root).forEach((x) => x.setAttribute('aria-pressed', x === b)); $('#rev', root).innerHTML = body(); });
    toast(`Scored ${score.toFixed(1)} of ${max}`);
  }

  return () => { clearInterval(timer); };
}
