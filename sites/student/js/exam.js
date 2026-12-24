import { esc, $, $$, toast, CHEVRON } from './util.js';
import { store } from './store.js';
import { rest } from './config.js';
import { ask, riseIn, skeleton } from './motion.js';
import { BOARDS, boardOf, byYear, clock, paperTitle, secondsLeft } from './papers.js';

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

let bank; // the list of papers, asked for once per visit
const loadBank = () => (bank ??= rest('tests?select=*,questions(count)&order=year.desc,created_at.desc').catch((e) => { bank = null; throw e; }));

export async function exams(root, query = {}) {
  let tests;
  try {
    tests = await loadBank();
  } catch (e) {
    root.innerHTML = `<h1>Papers and mocks</h1>${OFFLINE}<p class="muted" style="margin-top:12px">${esc(e.name === 'AbortError' ? 'The request timed out.' : e.message)}</p><p><button class="btn" id="retry">Try again</button></p>`;
    $('#retry', root).addEventListener('click', () => { root.innerHTML = skeleton(); exams(root, query); });
    return;
  }
  const code = query.exam || '';
  let board = '';
  let term = '';
  root.innerHTML = `<h1>Papers and mocks</h1><p class="muted">Timed practice with the same marking as the exam: ${MARKS} marks right, −${NEGATIVE} for a wrong answer.</p>
    <input class="field" id="q" type="search" placeholder="Search papers" aria-label="Search papers">
    <div class="chips" id="boards">${['', ...BOARDS].map((b) => `<button class="chip" data-b="${b}" aria-pressed="${board === b}">${b || 'All'}</button>`).join('')}</div>
    <div id="list"></div>`;
  const row = (t) => {
    const n = t.questions?.[0]?.count ?? 0;
    const about = [t.exam_code, t.paper_type, n && `${n} question${n === 1 ? '' : 's'}`].filter(Boolean).join(' · ');
    return `<a class="open-row" href="#/exam/${esc(t.id)}"><span><b>${esc(paperTitle(t))}</b><small>${esc(about)}</small></span>${CHEVRON}</a>`;
  };
  const draw = () => {
    const shown = tests.filter((t) => (!code || t.exam_code === code) && (!board || boardOf(t) === board) && (!term || `${t.title} ${t.exam_code} ${t.year}`.toLowerCase().includes(term)));
    $('#list', root).innerHTML = byYear(shown).map(([year, list]) => `<h2 class="year"><span>${year}</span><small>${list.length}</small></h2><div class="rows">${list.map(row).join('')}</div>`).join('') || '<p class="muted" style="margin-top:24px">No papers match.</p>';
  };
  $('#boards', root).addEventListener('click', (e) => {
    const b = e.target.closest('[data-b]'); if (!b) return;
    board = b.dataset.b; $$('#boards .chip', root).forEach((x) => x.setAttribute('aria-pressed', x === b)); draw();
  });
  $('#q', root).addEventListener('input', (e) => { term = e.target.value.trim().toLowerCase(); draw(); });
  draw();
}

export async function examStart(root, id) {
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
  const marked = new Set();
  const keyed = qs.filter((q) => q.right >= 0).length;
  let answers = [];
  let cur = 0;
  let end = 0;
  let timer = null;
  let over = false;

  function intro() {
    root.innerHTML = `<p><a href="#/exams">← Papers</a></p><div class="card tint" style="max-width:640px"><span class="eyebrow">${esc(test.exam_code || '')} ${esc(test.year || '')}</span><h1 class="small">${esc(title)}</h1>
      <ul class="facts"><li>${qs.length} questions</li><li>${mins} minutes</li><li>${marksRight} marks for a right answer, ${marksWrong ? `−${marksWrong} for a wrong one` : 'nothing taken off for a wrong one'}</li><li>Leave a question blank to skip it with no penalty</li></ul>
      ${keyed < qs.length ? `<p class="notice warn">${keyed ? `${keyed} of ${qs.length} questions have an official answer key. The rest can be attempted but are not scored.` : 'This paper has no official answer keys yet, so it can be attempted but not scored.'}</p>` : ''}
      <button class="btn primary" id="go">Start the paper</button></div>`;
    $('#go', root).addEventListener('click', run);
  }

  function run() {
    answers = new Array(qs.length).fill(-1);
    marked.clear();
    cur = 0;
    over = false;
    end = Date.now() + total * 1000;
    frame();
    clearInterval(timer);
    timer = setInterval(tick, 1000);
    question();
    scrollTo(0, 0);
  }

  function tick() {
    const left = secondsLeft(end);
    const t = $('#timer', root);
    if (t) { t.textContent = clock(left); t.classList.toggle('low', left <= 300); }
    if (left <= 0) finish(true);
  }

  /** The parts that stay put: title, clock and question numbers. */
  function frame() {
    root.innerHTML = `<div class="exam-top"><b>${esc(title)}</b><span class="timer" id="timer" role="timer">${clock(total)}</span></div>
      <div class="exam-layout"><section id="question" tabindex="-1"></section>
        <aside class="card"><b>Questions</b><p class="muted" id="count"></p>
          <div class="palette">${qs.map((_, i) => `<button data-go="${i}">${i + 1}</button>`).join('')}</div>
          <button class="btn wide" id="submit">Submit paper</button></aside></div>`;
    $('.palette', root).addEventListener('click', (e) => { const b = e.target.closest('[data-go]'); if (b) go(+b.dataset.go); });
    $('#submit', root).addEventListener('click', () => finish(false));
  }

  function go(n) {
    cur = n;
    question();
    scrollTo(0, 0);
    $('#question', root).focus({ preventScroll: true });
  }

  /** Draws one question. Choosing an answer afterwards only changes marks(). */
  function question() {
    const q = qs[cur];
    const box = $('#question', root);
    box.innerHTML = `${q.direction ? `<div class="notice" style="margin-bottom:12px">${esc(q.direction)}</div>` : ''}
      ${q.passage ? `<div class="passage">${esc(q.passage)}</div>` : ''}
      ${q.image ? `<img class="q-img" src="${esc(q.image)}" alt="Picture for question ${cur + 1}">` : ''}
      <span class="eyebrow">Question ${cur + 1} of ${qs.length}${q.subject ? ' · ' + esc(q.subject) : ''}</span>
      <div class="qtext">${esc(q.text)}</div>
      <div>${q.opts.map((o, i) => `<button class="option" data-i="${i}"><kbd>${String.fromCharCode(65 + i)}</kbd><span>${esc(o.text)}</span></button>`).join('')}</div>
      <div class="row between moves">
        <span class="row"><button class="btn" id="prev" ${cur ? '' : 'disabled'}>Previous</button><button class="btn" id="clear">Clear</button><button class="btn" id="mark"></button></span>
        <button class="btn primary" id="next">${cur === qs.length - 1 ? 'Review and submit' : 'Next'}</button>
      </div>`;
    $$('.option', box).forEach((b) => b.addEventListener('click', () => { answers[cur] = +b.dataset.i; marks(); }));
    $('#prev', box).addEventListener('click', () => go(cur - 1));
    $('#clear', box).addEventListener('click', () => { answers[cur] = -1; marks(); });
    $('#mark', box).addEventListener('click', () => { if (marked.has(cur)) marked.delete(cur); else marked.add(cur); marks(); });
    $('#next', box).addEventListener('click', () => (cur < qs.length - 1 ? go(cur + 1) : finish(false)));
    marks();
    riseIn(box);
  }

  /** Shows what is chosen, marked and answered, without redrawing anything. */
  function marks() {
    $$('#question .option', root).forEach((b, i) => { const on = answers[cur] === i; b.classList.toggle('picked', on); b.setAttribute('aria-pressed', on); });
    $('#clear', root).disabled = answers[cur] < 0;
    $('#mark', root).textContent = marked.has(cur) ? 'Unmark' : 'Mark for review';
    $('#mark', root).setAttribute('aria-pressed', marked.has(cur));
    $('#count', root).textContent = `${answers.filter((a) => a >= 0).length} of ${qs.length} answered`;
    $$('[data-go]', root).forEach((b, i) => {
      const states = [answers[i] >= 0 && 'answered', marked.has(i) && 'marked', i === cur && 'current'].filter(Boolean);
      b.className = states.join(' ');
      b.setAttribute('aria-label', [`Question ${i + 1}`, ...states].join(', '));
    });
  }

  async function finish(timeUp) {
    if (over) return;
    const open = answers.filter((a) => a < 0).length;
    if (!timeUp && open) {
      const yes = await ask(root, 'Submit the paper?', `${open} question${open === 1 ? ' is' : 's are'} unanswered. Submit anyway?`, 'Submit', 'Keep going');
      if (!yes || over) return;
    }
    over = true;
    clearInterval(timer);
    let ok = 0, bad = 0;
    qs.forEach((q, i) => { if (answers[i] < 0 || q.right < 0) return; if (answers[i] === q.right) ok++; else bad++; });
    const score = ok * marksRight - bad * marksWrong;
    store.addXp(ok * 4);
    result(ok, bad, score, keyed * marksRight, timeUp);
  }

  function result(ok, bad, score, max, timeUp) {
    let show = 'all';
    const body = () => qs.map((q, i) => ({ q, i })).filter(({ q, i }) => show === 'all' || (show === 'wrong' && q.right >= 0 && answers[i] >= 0 && answers[i] !== q.right) || (show === 'skipped' && answers[i] < 0))
      .map(({ q, i }) => `<article class="card" style="margin-bottom:12px"><span class="eyebrow">Question ${i + 1}</span>
        ${q.passage ? `<div class="passage">${esc(q.passage)}</div>` : ''}<div class="qtext">${esc(q.text)}</div>
        ${q.opts.map((o, k) => `<div class="option ${k === q.right ? 'right' : k !== answers[i] ? 'dim' : q.right < 0 ? 'picked' : 'wrong'}"><kbd>${String.fromCharCode(65 + k)}</kbd><span>${esc(o.text)}</span></div>`).join('')}
        <p class="verdict ${q.right < 0 || answers[i] < 0 ? '' : answers[i] === q.right ? 'ok' : 'no'}">${q.right < 0 ? (answers[i] < 0 ? 'Skipped · no answer key' : 'Not scored · no answer key') : answers[i] < 0 ? 'Skipped' : answers[i] === q.right ? 'Correct' : 'Wrong'}</p>
        ${q.why ? `<p class="explain">${esc(q.why)}</p>` : ''}</article>`).join('') || '<p class="muted">Nothing to show here.</p>';
    root.innerHTML = `<p><a href="#/exams">← Papers</a></p><h1>${esc(title)}</h1>${timeUp ? '<div class="notice warn" style="margin-bottom:12px">Time is up, so your paper was submitted.</div>' : ''}
      <div class="card stats four"><div class="stat"><span class="eyebrow">Score</span><b>${score.toFixed(1)} / ${max}</b></div><div class="stat"><span class="eyebrow">Right</span><b>${ok}</b></div><div class="stat"><span class="eyebrow">Wrong</span><b>${bad}</b></div><div class="stat"><span class="eyebrow">Skipped</span><b>${answers.filter((a) => a < 0).length}</b></div></div>${keyed < qs.length ? `<p class="muted" style="margin-top:12px">${qs.length - keyed} question${qs.length - keyed === 1 ? ' has' : 's have'} no official answer key and ${qs.length - keyed === 1 ? 'was' : 'were'} not scored.</p>` : ''}
      <p style="margin-top:20px"><button class="btn primary" id="again">Try again</button></p>
      <h2 class="group">Review</h2><div class="chips" id="f" style="margin-bottom:14px">${['all', 'wrong', 'skipped'].map((f) => `<button class="chip" data-f="${f}" aria-pressed="${f === 'all'}">${f[0].toUpperCase() + f.slice(1)}</button>`).join('')}</div><div id="rev">${body()}</div>`;
    scrollTo(0, 0);
    riseIn(root);
    $('#again', root).addEventListener('click', () => { intro(); scrollTo(0, 0); riseIn(root); });
    $('#f', root).addEventListener('click', (e) => { const b = e.target.closest('[data-f]'); if (!b) return; show = b.dataset.f; $$('#f .chip', root).forEach((x) => x.setAttribute('aria-pressed', x === b)); $('#rev', root).innerHTML = body(); });
    toast(`Scored ${score.toFixed(1)} of ${max}`);
  }

  intro();
  return () => { over = true; clearInterval(timer); };
}
