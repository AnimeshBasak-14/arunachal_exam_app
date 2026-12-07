import { api, all } from './api.js';
import { esc, $, $$, badge, STATUSES } from './util.js';
import { openEditor } from './editor.js';

const PAGE = 25;

export async function questions(root, q = {}) {
  const tests = await all('tests?select=id,exam_code,year,paper_type,title&order=year.desc');
  const codes = [...new Set(tests.map((t) => t.exam_code).filter(Boolean))].sort();
  const years = [...new Set(tests.map((t) => t.year).filter(Boolean))].sort((a, b) => b - a);
  const st = { status: q.status || '', code: '', year: '', test: q.test || '', term: '', page: 0 };

  root.innerHTML = `<span class="eyebrow">Questions</span><h1>Browse and review</h1>
    <div class="toolbar">
      <label class="field grow"><span>Search</span><input class="in" id="s" type="search" placeholder="Words in the question"></label>
      <label class="field"><span>Status</span><select class="in" id="st"><option value="">Any</option>${STATUSES.map((s) => `<option ${st.status === s ? 'selected' : ''}>${s}</option>`).join('')}</select></label>
      <label class="field"><span>Exam</span><select class="in" id="c"><option value="">Any</option>${codes.map((c) => `<option>${esc(c)}</option>`).join('')}</select></label>
      <label class="field"><span>Year</span><select class="in" id="y"><option value="">Any</option>${years.map((y) => `<option>${esc(y)}</option>`).join('')}</select></label>
      <label class="field"><span>Paper</span><select class="in" id="t"><option value="">Any</option>${tests.map((t) => `<option value="${esc(t.id)}" ${st.test === String(t.id) ? 'selected' : ''}>${esc(t.title || `${t.exam_code} ${t.year}`)}</option>`).join('')}</select></label>
    </div>
    <div id="out"></div>`;

  async function load() {
    const out = $('#out', root);
    out.innerHTML = '<p class="muted">Loading…</p>';
    const inner = st.code || st.year;
    let path = `questions?select=id,question_number,question_text,subject,review_status,correct_answer,correct_option,tests${inner ? '!inner' : ''}(exam_code,year,paper_type,title)&order=id.asc`;
    if (st.status === 'unreviewed') path += '&or=(review_status.eq.unreviewed,review_status.is.null)';
    else if (st.status) path += `&review_status=eq.${st.status}`;
    if (st.code) path += `&tests.exam_code=eq.${encodeURIComponent(st.code)}`;
    if (st.year) path += `&tests.year=eq.${encodeURIComponent(st.year)}`;
    if (st.test) path += `&test_id=eq.${encodeURIComponent(st.test)}`;
    if (st.term) path += `&question_text=ilike.*${encodeURIComponent(st.term.replace(/[*,()]/g, ' '))}*`;
    let res;
    try { res = await api(path, { count: true, range: [st.page * PAGE, st.page * PAGE + PAGE - 1] }); }
    catch (e) {
      // Older tables may not have every column; retry with the basics.
      if (/column/i.test(e.message)) res = await api(path.replace(',correct_answer,correct_option', '').replace(',review_status', ''), { count: true, range: [st.page * PAGE, st.page * PAGE + PAGE - 1] });
      else throw e;
    }
    const rows = res.data, total = res.count ?? rows.length;
    out.innerHTML = `<p class="muted">${total} question${total === 1 ? '' : 's'}</p>
      <div class="tbl-wrap"><table class="tbl"><thead><tr><th>#</th><th>Paper</th><th>Question</th><th>Subject</th><th>Key</th><th>Status</th></tr></thead><tbody>
      ${rows.map((r) => `<tr data-id="${esc(r.id)}" tabindex="0"><td>${esc(r.question_number ?? '')}</td><td style="white-space:nowrap">${esc(r.tests?.exam_code || '')} ${esc(r.tests?.year || '')}</td><td class="q"><span>${esc(r.question_text)}</span></td><td>${esc(r.subject || '')}</td><td>${(r.correct_option || r.correct_answer) ? esc(String(r.correct_option || r.correct_answer).toUpperCase()) : '<span class="muted">none</span>'}</td><td>${badge(r.review_status)}</td></tr>`).join('') || '<tr><td colspan="6" class="muted" style="padding:24px;text-align:center">No questions match.</td></tr>'}
      </tbody></table></div>
      <div class="pager"><span class="muted">Page ${st.page + 1} of ${Math.max(1, Math.ceil(total / PAGE))}</span><button class="btn sm" id="pv" ${st.page ? '' : 'disabled'}>Previous</button><button class="btn sm" id="nx" ${(st.page + 1) * PAGE >= total ? 'disabled' : ''}>Next</button></div>`;
    const open = (tr) => openEditor(tr.dataset.id, load).catch((e) => alert(e.message));
    $$('tbody tr[data-id]', out).forEach((tr) => { tr.onclick = () => open(tr); tr.onkeydown = (e) => { if (e.key === 'Enter') open(tr); }; });
    $('#pv', out).onclick = () => { st.page--; load(); };
    $('#nx', out).onclick = () => { st.page++; load(); };
  }

  const bind = (id, key, ev = 'change') => $(id, root).addEventListener(ev, (e) => { st[key] = e.target.value; st.page = 0; load().catch(fail); });
  const fail = (e) => { $('#out', root).innerHTML = `<div class="notice warn">${esc(e.message)}</div>`; };
  bind('#st', 'status'); bind('#c', 'code'); bind('#y', 'year'); bind('#t', 'test');
  let timer;
  $('#s', root).addEventListener('input', (e) => { clearTimeout(timer); timer = setTimeout(() => { st.term = e.target.value.trim(); st.page = 0; load().catch(fail); }, 350); });
  await load();
}
