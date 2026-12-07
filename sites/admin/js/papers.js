import { api } from './api.js';
import { esc, $, $$, toast, modal } from './util.js';

export async function papers(root) {
  async function load() {
    const { data } = await api('tests?select=*,questions(count)&order=year.desc,created_at.desc.nullslast');
    root.innerHTML = `<div class="row between"><div><span class="eyebrow">Papers</span><h1 style="margin:0">Previous papers and mocks</h1></div><a class="btn primary" href="#/import">Import a paper</a></div>
      <div class="tbl-wrap" style="margin-top:18px"><table class="tbl"><thead><tr><th>Title</th><th>Exam</th><th>Year</th><th>Type</th><th>Questions</th><th></th></tr></thead><tbody>
      ${data.map((t) => `<tr style="cursor:default"><td><b>${esc(t.title || '—')}</b></td><td>${esc(t.exam_code || '')}</td><td>${esc(t.year || '')}</td><td>${esc(t.paper_type || '')}</td><td>${t.questions?.[0]?.count ?? 0}</td>
        <td style="white-space:nowrap"><a class="btn sm" href="#/questions?test=${esc(t.id)}">Questions</a> <button class="btn sm" data-edit="${esc(t.id)}">Edit</button> <button class="btn sm danger" data-del="${esc(t.id)}">Delete</button></td></tr>`).join('') || '<tr><td colspan="6" class="muted" style="padding:24px;text-align:center">No papers yet.</td></tr>'}
      </tbody></table></div>`;
    $$('[data-edit]', root).forEach((b) => b.onclick = () => edit(data.find((t) => String(t.id) === b.dataset.edit)));
    $$('[data-del]', root).forEach((b) => b.onclick = () => remove(data.find((t) => String(t.id) === b.dataset.del)));
  }

  function edit(t) {
    modal((box, close) => {
      box.innerHTML = `<h2>Edit paper</h2><form novalidate>
        <label class="field"><span>Title</span><input class="in" name="title" value="${esc(t.title)}"></label>
        <div class="two"><label class="field"><span>Exam code</span><input class="in" name="code" value="${esc(t.exam_code)}"></label>
        <label class="field"><span>Year</span><input class="in" name="year" type="number" value="${esc(t.year)}"></label></div>
        <label class="field"><span>Type</span><select class="in" name="type">${['PYQ', 'MOCK'].map((x) => `<option ${String(t.paper_type).toUpperCase() === x ? 'selected' : ''}>${x}</option>`).join('')}</select></label>
        <p class="err" id="e" role="alert"></p><div class="row" style="justify-content:flex-end"><button type="button" class="btn" id="x">Cancel</button><button type="button" class="btn primary" id="ok">Save</button></div></form>`;
      $('#x', box).onclick = close;
      $('#ok', box).onclick = async () => {
        const f = $('form', box);
        try {
          await api(`tests?id=eq.${encodeURIComponent(t.id)}`, { method: 'PATCH', body: { title: f.title.value.trim(), exam_code: f.code.value.trim(), year: Number(f.year.value) || null, paper_type: f.type.value } });
          toast('Paper saved'); close(); load();
        } catch (e) { $('#e', box).textContent = e.message; }
      };
    });
  }

  async function remove(t) {
    const n = t.questions?.[0]?.count ?? 0;
    const typed = prompt(`This deletes the paper${n ? ` and its ${n} questions` : ''}. It cannot be undone.\nType DELETE to confirm.`);
    if (typed !== 'DELETE') return;
    try {
      const tid = encodeURIComponent(t.id);
      if (n) {
        const ids = (await api(`questions?select=id&test_id=eq.${tid}`, { range: [0, 4999] })).data.map((q) => q.id);
        for (let i = 0; i < ids.length; i += 100) await api(`question_flags?question_id=in.(${ids.slice(i, i + 100).join(',')})`, { method: 'DELETE' });
        await api(`questions?test_id=eq.${tid}`, { method: 'DELETE' });
      }
      await api(`question_groups?test_id=eq.${tid}`, { method: 'DELETE' });
      await api(`tests?id=eq.${encodeURIComponent(t.id)}`, { method: 'DELETE' });
      toast('Paper deleted'); load();
    } catch (e) { alert(e.message); }
  }
  await load();
}
