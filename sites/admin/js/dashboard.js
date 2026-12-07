import { api } from './api.js';
import { esc, STATUSES, badge } from './util.js';

const count = async (path) => (await api(path, { count: true, range: [0, 0] })).count ?? 0;

export async function dashboard(root) {
  const [total, tests, flags, ...byStatus] = await Promise.all([
    count('questions?select=id'),
    count('tests?select=id'),
    count('question_flags?select=id&resolved=eq.false').catch(() => null),
    ...STATUSES.map((s) => count(`questions?select=id&review_status=eq.${s}`).catch(() => null)),
  ]);
  const reviewed = byStatus[1] ?? 0;
  const pct = total ? Math.round((reviewed / total) * 100) : 0;
  const recent = (await api('tests?select=id,title,exam_code,year,paper_type,created_at&order=created_at.desc.nullslast&limit=5')).data;
  root.innerHTML = `<span class="eyebrow">Overview</span><h1>Question bank</h1>
    <div class="grid cols-3">
      <div class="card tint stat"><span class="eyebrow">Questions</span><b>${total}</b><span class="muted">across ${tests} papers</span></div>
      <div class="card stat"><span class="eyebrow">Approved</span><b>${byStatus[1] ?? '—'}</b><div class="bar" style="margin-top:8px"><i style="width:${pct}%"></i></div></div>
      <div class="card stat"><span class="eyebrow">Needs review</span><b>${(byStatus[0] ?? 0) + (byStatus[2] ?? 0)}</b><a href="#/questions?status=unreviewed">Start reviewing</a></div>
    </div>
    <h2 style="margin-top:32px">By status</h2>
    <div class="row">${STATUSES.map((s, i) => `<a class="list-item" style="min-width:210px" href="#/questions?status=${s}">${badge(s)}<b>${byStatus[i] ?? '—'}</b></a>`).join('')}</div>
    ${flags != null ? `<p style="margin-top:16px"><a class="btn" href="#/flags">${flags} open flags to review</a></p>` : ''}
    <h2 style="margin-top:32px">Latest papers</h2>
    <div class="grid">${recent.map((t) => `<a class="list-item" href="#/questions?test=${esc(t.id)}"><span><b>${esc(t.title || `${t.exam_code} ${t.year}`)}</b><br><span class="muted" style="font-size:.88rem">${esc(t.exam_code || '')} · ${esc(t.year || '')} · ${esc(t.paper_type || '')}</span></span><span class="pill">Open</span></a>`).join('') || '<p class="muted">No papers yet.</p>'}</div>
    <div class="row" style="margin-top:28px"><a class="btn primary" href="#/import">Import questions</a><a class="btn" href="#/papers">Manage papers</a></div>`;
}
