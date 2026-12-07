import { api, all } from './api.js';
import { esc, $, normText, toast } from './util.js';

const TEMPLATE = ['examcode', 'year', 'papertype', 'testtitle', 'questionnumber', 'subject', 'topic', 'difficulty', 'questiontext', 'optiona', 'optionb', 'optionc', 'optiond', 'correctanswer', 'solution'];
const SAMPLE = ['APPSC', '2024', 'PYQ', 'APPSC CCE Prelims 2024 GS Paper 1', '1', 'Arunachal GK', 'Districts', 'easy', 'Which is the capital of Arunachal Pradesh?', 'Itanagar', 'Naharlagun', 'Pasighat', 'Ziro', 'a', 'Itanagar is the state capital.'];
const keyOf = (r) => `${r.code}|${r.year}|${r.type}|${r.title}`.toLowerCase();

function parse(rows) {
  const head = rows[0].map((h) => String(h ?? '').toLowerCase().replace(/[^a-z0-9]/g, ''));
  const col = (name, ...alts) => [name, ...alts].map((n) => head.indexOf(n)).find((i) => i >= 0) ?? -1;
  const idx = {
    code: col('examcode', 'exam'), year: col('year'), type: col('papertype', 'type'), title: col('testtitle', 'title', 'paper'),
    num: col('questionnumber', 'qno', 'number'), subject: col('subject'), topic: col('topic'), diff: col('difficulty'),
    text: col('questiontext', 'question'), a: col('optiona', 'a'), b: col('optionb', 'b'), c: col('optionc', 'c'), d: col('optiond', 'd'),
    key: col('correctanswer', 'correctoption', 'answer'), sol: col('solution', 'explanation'),
  };
  if (idx.text < 0) throw new Error('No "questiontext" column found. Download the template to see the expected columns.');
  const out = [];
  for (let i = 1; i < rows.length; i++) {
    const r = rows[i];
    if (!r || !r.some((c) => String(c ?? '').trim())) continue;
    const g = (k) => (idx[k] >= 0 && r[idx[k]] != null ? String(r[idx[k]]).trim() : '');
    const key = g('key').toLowerCase().replace(/[^a-d]/g, '')[0] || '';
    const q = {
      line: i + 1, code: g('code') || 'APPSC', year: Number(g('year')) || new Date().getFullYear(), type: (g('type') || 'PYQ').toUpperCase(),
      title: g('title'), num: Number(g('num')) || 0, subject: g('subject'), topic: g('topic'), diff: g('diff').toLowerCase(),
      text: g('text'), opts: ['a', 'b', 'c', 'd'].map((k) => g(k)), key, sol: g('sol'), issues: [], warns: [], dup: '',
    };
    q.title ||= `${q.code} ${q.year} ${q.type}`;
    if (!q.text) q.issues.push('Question text is empty');
    if (q.opts.filter(Boolean).length < 2) q.issues.push('Needs at least two options');
    if (!['PYQ', 'MOCK'].includes(q.type)) q.warns.push(`Paper type "${q.type}" is not PYQ or MOCK`);
    if (!q.key) q.warns.push('No answer key, students will see no right answer');
    else if (!q.opts['abcd'.indexOf(q.key)]) q.issues.push(`Answer key ${q.key.toUpperCase()} points to an empty option`);
    out.push(q);
  }
  return out;
}

export async function importer(root) {
  let rows = [];
  let fileName = '';
  root.innerHTML = `<span class="eyebrow">Import</span><h1>Add questions in bulk</h1>
    <p class="muted">Upload an Excel or CSV file. Rows are checked, compared with what is already in the bank, and only then imported. New questions arrive as <b>unreviewed</b>.</p>
    <div class="drop" id="drop"><p style="margin:0 0 12px"><b>Drop an .xlsx, .xls or .csv file here</b></p>
      <input type="file" id="file" accept=".xlsx,.xls,.csv" hidden>
      <div class="row" style="justify-content:center"><button class="btn primary" id="pick">Choose a file</button><button class="btn" id="tpl">Download template</button></div></div>
    <div id="work"></div>`;

  $('#tpl', root).onclick = () => {
    const csv = [TEMPLATE, SAMPLE].map((r) => r.map((c) => `"${c.replaceAll('"', '""')}"`).join(',')).join('\r\n');
    const a = Object.assign(document.createElement('a'), { href: URL.createObjectURL(new Blob(['﻿' + csv], { type: 'text/csv' })), download: 'dawnlit-question-template.csv' });
    a.click(); URL.revokeObjectURL(a.href);
  };
  const drop = $('#drop', root);
  $('#pick', root).onclick = () => $('#file', root).click();
  $('#file', root).onchange = (e) => e.target.files[0] && read(e.target.files[0]);
  drop.addEventListener('dragover', (e) => { e.preventDefault(); drop.classList.add('over'); });
  drop.addEventListener('dragleave', () => drop.classList.remove('over'));
  drop.addEventListener('drop', (e) => { e.preventDefault(); drop.classList.remove('over'); if (e.dataTransfer.files[0]) read(e.dataTransfer.files[0]); });

  async function read(file) {
    const work = $('#work', root);
    if (!window.XLSX) { work.innerHTML = '<div class="notice warn" style="margin-top:16px">The spreadsheet reader has not loaded. Check your connection and reload.</div>'; return; }
    try {
      const wb = XLSX.read(new Uint8Array(await file.arrayBuffer()), { type: 'array' });
      const data = XLSX.utils.sheet_to_json(wb.Sheets[wb.SheetNames[0]], { header: 1, defval: '', raw: false });
      if (data.length < 2) throw new Error('The sheet has no rows.');
      rows = parse(data);
      fileName = file.name;
      await review();
    } catch (e) { work.innerHTML = `<div class="notice warn" style="margin-top:16px">${esc(e.message)}</div>`; }
  }

  async function scan(scope) {
    rows.forEach((r) => { r.dup = ''; });
    const seen = new Map();
    const mark = (r, why) => { if (!r.dup) r.dup = why; };
    const keys = (r) => [normText(r.text), normText(r.text).slice(0, 80)];
    // Existing questions to compare against.
    let existing = [];
    if (scope === 'all') existing = await all('questions?select=question_text&order=id.asc');
    else {
      const wanted = new Set(rows.map(keyOf));
      const tests = await all('tests?select=id,exam_code,year,paper_type,title');
      const ids = tests.filter((t) => wanted.has(keyOf({ code: t.exam_code, year: t.year, type: String(t.paper_type).toUpperCase(), title: t.title }))).map((t) => t.id);
      if (ids.length) existing = await all(`questions?select=question_text&test_id=in.(${ids.map(encodeURIComponent).join(',')})`);
    }
    const full = new Set(existing.map((e) => normText(e.question_text)));
    const head = new Set(existing.map((e) => normText(e.question_text).slice(0, 80)));
    for (const r of rows) {
      const [f, h] = keys(r);
      if (!f) continue;
      if (full.has(f)) mark(r, 'Already in the bank');
      else if (seen.has(f)) mark(r, `Same as row ${seen.get(f)} in this file`);
      else if (f.length >= 40 && head.has(h)) mark(r, 'Starts like an existing question');
      if (!seen.has(f)) seen.set(f, r.line);
    }
  }

  async function review() {
    const work = $('#work', root);
    work.innerHTML = '<p class="muted" style="margin-top:16px">Checking for duplicates…</p>';
    let scope = 'paper';
    let keepDups = false;
    await scan(scope);
    const draw = () => {
      const bad = rows.filter((r) => r.issues.length);
      const dups = rows.filter((r) => !r.issues.length && r.dup);
      const ready = rows.filter((r) => !r.issues.length && (keepDups || !r.dup));
      const papers = new Map(); rows.forEach((r) => papers.set(keyOf(r), r));
      work.innerHTML = `<div class="card solid" style="margin-top:18px"><b>${esc(fileName)}</b>
        <div class="row" style="margin-top:8px;gap:20px"><span>${rows.length} rows</span><span style="color:var(--success)">${ready.length} ready</span><span style="color:var(--review)">${dups.length} possible duplicates</span><span style="color:var(--danger)">${bad.length} with errors</span><span class="muted">${papers.size} paper${papers.size === 1 ? '' : 's'}</span></div>
        <div class="toolbar" style="margin-bottom:0"><label class="field"><span>Compare with</span><select class="in" id="scope"><option value="paper" ${scope === 'paper' ? 'selected' : ''}>The same paper only</option><option value="all" ${scope === 'all' ? 'selected' : ''}>Every question in the bank</option></select></label>
          <label class="row" style="min-height:44px"><input type="checkbox" id="keep" ${keepDups ? 'checked' : ''}> Import duplicates anyway</label></div></div>
        <div class="tbl-wrap" style="margin-top:14px;max-height:420px;overflow:auto"><table class="tbl"><thead><tr><th>Row</th><th>Paper</th><th>Question</th><th>Key</th><th>Check</th></tr></thead><tbody>
        ${rows.slice(0, 300).map((r) => `<tr class="${r.dup && !keepDups ? 'dup' : ''}" style="cursor:default"><td>${r.line}</td><td style="white-space:nowrap">${esc(r.code)} ${esc(r.year)}</td><td class="q"><span>${esc(r.text)}</span></td><td>${r.key ? r.key.toUpperCase() : '—'}</td><td style="color:${r.issues.length ? 'var(--danger)' : r.dup || r.warns.length ? 'var(--review)' : 'var(--success)'}">${esc([...r.issues, r.dup, ...r.warns].filter(Boolean).join('; ') || 'OK')}</td></tr>`).join('')}
        </tbody></table></div>${rows.length > 300 ? `<p class="muted">Showing the first 300 of ${rows.length} rows. All rows are checked and imported.</p>` : ''}
        <div class="row" style="margin-top:16px"><button class="btn primary" id="go" ${ready.length ? '' : 'disabled'}>Import ${ready.length} question${ready.length === 1 ? '' : 's'}</button><button class="btn" id="cancel">Start over</button></div>
        <div class="log" id="log" hidden style="margin-top:14px"></div>`;
      $('#scope', work).onchange = async (e) => { scope = e.target.value; work.insertAdjacentHTML('afterbegin', '<p class="muted">Comparing…</p>'); await scan(scope); draw(); };
      $('#keep', work).onchange = (e) => { keepDups = e.target.checked; draw(); };
      $('#cancel', work).onclick = () => { rows = []; work.innerHTML = ''; $('#file', root).value = ''; };
      $('#go', work).onclick = () => run(ready);
    };
    draw();
  }

  async function run(ready) {
    const work = $('#work', root);
    const log = $('#log', work);
    log.hidden = false;
    const say = (m, cls = '') => { log.insertAdjacentHTML('beforeend', `<div class="${cls}">${esc(m)}</div>`); log.scrollTop = log.scrollHeight; };
    work.querySelectorAll('button,input,select').forEach((el) => { el.disabled = true; });
    let inserted = 0, failed = 0;
    const groups = new Map();
    ready.forEach((r) => { const k = keyOf(r); groups.set(k, [...(groups.get(k) || []), r]); });
    for (const [, list] of groups) {
      const first = list[0];
      try {
        // Reuse the paper when it already exists, otherwise create it.
        const found = (await api(`tests?select=id&exam_code=eq.${encodeURIComponent(first.code)}&year=eq.${first.year}&paper_type=eq.${first.type}&title=eq.${encodeURIComponent(first.title)}&limit=1`)).data[0];
        const test = found || (await api('tests', { method: 'POST', body: { exam_code: first.code, year: first.year, paper_type: first.type, title: first.title } })).data[0];
        say(`${found ? 'Adding to' : 'Created'} paper: ${first.title}`);
        const start = found ? ((await api(`questions?select=id&test_id=eq.${test.id}`, { count: true, range: [0, 0] })).count ?? 0) : 0;
        const body = list.map((r, i) => ({
          test_id: test.id, question_number: r.num || start + i + 1, question_text: r.text,
          options: r.opts.map((text, k) => ({ id: 'abcd'[k], text })).filter((o) => o.text),
          correct_answer: r.key || '', correct_option: r.key || null, explanation: r.sol || null, subject: r.subject || 'General', topic: r.topic || null,
          ...(r.diff ? { difficulty: r.diff[0].toUpperCase() + r.diff.slice(1) } : {}), review_status: 'unreviewed',
        }));
        for (let i = 0; i < body.length; i += 100) {
          const chunk = body.slice(i, i + 100);
          try { await api('questions', { method: 'POST', body: chunk, prefer: ['return=minimal'] }); inserted += chunk.length; say(`  imported ${Math.min(i + 100, body.length)} of ${body.length}`); }
          catch (e) { failed += chunk.length; say(`  batch ${i / 100 + 1} failed: ${e.message}`, 'bad'); }
        }
      } catch (e) { failed += list.length; say(`${first.title}: ${e.message}`, 'bad'); }
    }
    say(`Done. ${inserted} imported${failed ? `, ${failed} failed` : ''}.`, failed ? 'warn' : '');
    toast(`${inserted} questions imported`);
    const done = document.createElement('p');
    done.innerHTML = '<a class="btn primary" href="#/questions?status=unreviewed">Review the new questions</a>';
    work.append(done);
  }
}
