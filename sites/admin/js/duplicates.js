import { api, all } from './api.js';
import { esc, $, $$, normText, badge, toast } from './util.js';
import { openEditor } from './editor.js';

// Questions whose text is identical once punctuation and case are ignored. Very short
// texts (a single word or blank) are skipped: those are usually fragments whose options differ.
const MIN_LENGTH = 25;

export async function duplicates(root) {
  root.innerHTML = '<span class="eyebrow">Duplicates</span><h1>Repeated questions</h1><p class="muted">Reading the whole bank…</p>';
  const rows = await all('questions?select=id,test_id,question_number,question_text,correct_answer,correct_option,review_status,tests(exam_code,year,paper_type,title)&order=id.asc');
  const by = new Map();
  for (const r of rows) {
    const k = normText(r.question_text);
    if (k.length < MIN_LENGTH) continue;
    (by.get(k) ?? by.set(k, []).get(k)).push(r);
  }
  const groups = [...by.values()].filter((g) => g.length > 1).sort((a, b) => b.length - a.length);
  const extra = groups.reduce((n, g) => n + g.length - 1, 0);
  // Prefer to keep the approved one, then one with an answer key.
  const score = (r) => (r.review_status === 'approved' ? 2 : 0) + ((r.correct_option || r.correct_answer) ? 1 : 0);
  const keeper = (g) => [...g].sort((a, b) => score(b) - score(a))[0];

  const remove = async (ids) => {
    for (let i = 0; i < ids.length; i += 50) {
      const part = ids.slice(i, i + 50).map(encodeURIComponent).join(',');
      await api(`question_flags?question_id=in.(${part})`, { method: 'DELETE' });
      await api(`questions?id=in.(${part})`, { method: 'DELETE' });
    }
  };

  root.innerHTML = `<span class="eyebrow">Duplicates</span><h1>Repeated questions</h1>
    <p class="muted">${groups.length} groups of identical questions, ${extra} extra copies in ${rows.length} questions. Nothing is removed until you choose. Delete the extra copies of a group, or open any copy to edit it.</p>
    <div id="groups">${groups.slice(0, 100).map((g, gi) => {
      const keep = keeper(g);
      return `<section class="card solid" style="margin-bottom:14px" data-g="${gi}"><div class="row between"><b style="max-width:70ch">${esc(g[0].question_text.slice(0, 160))}</b><button class="btn sm danger" data-prune="${gi}">Keep one, delete ${g.length - 1}</button></div>
        <div class="tbl-wrap" style="margin-top:10px"><table class="tbl" style="min-width:520px"><tbody>${g.map((r) => `<tr data-open="${esc(r.id)}"><td style="white-space:nowrap">${esc(r.tests?.exam_code || '')} ${esc(r.tests?.year || '')}</td><td>${esc(r.tests?.title || '')} · Q${esc(r.question_number ?? '')}</td><td>${(r.correct_option || r.correct_answer) ? 'Key ' + esc(String(r.correct_option || r.correct_answer).toUpperCase()) : '<span class="muted">no key</span>'}</td><td>${badge(r.review_status)}</td><td>${r.id === keep.id ? '<span class="pill">kept</span>' : ''}</td></tr>`).join('')}</tbody></table></div></section>`;
    }).join('') || '<p class="notice">No repeated questions found.</p>'}</div>
    ${groups.length > 100 ? `<p class="muted">Showing the first 100 groups. Clean these, then reload to see the next.</p>` : ''}`;

  $$('[data-open]', root).forEach((tr) => { tr.style.cursor = 'pointer'; tr.onclick = () => openEditor(tr.dataset.open, () => duplicates(root)).catch((e) => alert(e.message)); });
  $$('[data-prune]', root).forEach((b) => b.onclick = async () => {
    const g = groups[+b.dataset.prune];
    const keep = keeper(g);
    if (!confirm(`Delete ${g.length - 1} extra cop${g.length === 2 ? 'y' : 'ies'} and keep the one marked "kept"? This cannot be undone.`)) return;
    b.disabled = true;
    try { await remove(g.filter((r) => r.id !== keep.id).map((r) => r.id)); toast('Duplicates deleted'); duplicates(root); }
    catch (e) { alert(e.message); b.disabled = false; }
  });
}
