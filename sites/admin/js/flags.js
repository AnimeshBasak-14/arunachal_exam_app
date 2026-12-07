import { api } from './api.js';
import { esc, $, $$, badge, toast } from './util.js';
import { openEditor } from './editor.js';

export async function flags(root) {
  async function load() {
    const { data: fl } = await api('question_flags?select=*&resolved=eq.false&order=created_at.desc.nullslast', { range: [0, 199] });
    const ids = [...new Set(fl.map((f) => f.question_id).filter(Boolean))];
    const qs = ids.length ? (await api(`questions?select=id,question_text,review_status&id=in.(${ids.map(encodeURIComponent).join(',')})`)).data : [];
    const byId = Object.fromEntries(qs.map((q) => [q.id, q]));
    root.innerHTML = `<span class="eyebrow">Flags</span><h1>Reported questions</h1>
      <p class="muted">Problems raised by reviewers. Open one to fix it, then mark it resolved.</p>
      <div class="tbl-wrap"><table class="tbl"><thead><tr><th>Reported</th><th>Issue</th><th>Question</th><th>Status</th><th></th></tr></thead><tbody>
      ${fl.map((f) => { const q = byId[f.question_id]; return `<tr style="cursor:default"><td style="white-space:nowrap">${esc((f.created_at || '').slice(0, 10))}</td><td><b>${esc(f.issue_type || '')}</b><br><span class="muted" style="font-size:.85rem">${esc(f.notes || '')}</span></td><td class="q"><span>${q ? esc(q.question_text) : '<i class="muted">Question deleted</i>'}</span></td><td>${q ? badge(q.review_status) : ''}</td>
        <td style="white-space:nowrap">${q ? `<button class="btn sm" data-open="${esc(q.id)}">Open</button> <button class="btn sm primary" data-ok="${esc(q.id)}">Resolve</button> ` : ''}<button class="btn sm" data-clear="${esc(f.id)}">Dismiss</button></td></tr>`; }).join('') || '<tr><td colspan="5" class="muted" style="padding:24px;text-align:center">No flags. Nothing to review.</td></tr>'}
      </tbody></table></div>`;
    $$('[data-open]', root).forEach((b) => b.onclick = () => openEditor(b.dataset.open, load).catch((e) => alert(e.message)));
    $$('[data-ok]', root).forEach((b) => b.onclick = async () => {
      try {
        await api(`questions?id=eq.${encodeURIComponent(b.dataset.ok)}`, { method: 'PATCH', body: { review_status: 'approved', flag_reasons: [] } });
        await api(`question_flags?question_id=eq.${encodeURIComponent(b.dataset.ok)}`, { method: 'PATCH', body: { resolved: true } });
        toast('Resolved'); load();
      } catch (e) { alert(e.message); }
    });
    $$('[data-clear]', root).forEach((b) => b.onclick = async () => {
      try { await api(`question_flags?id=eq.${encodeURIComponent(b.dataset.clear)}`, { method: 'PATCH', body: { resolved: true } }); toast('Dismissed'); load(); }
      catch (e) { alert(e.message); }
    });
  }
  await load();
}
