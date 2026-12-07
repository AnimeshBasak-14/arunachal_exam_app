import { esc, topicLabel, TOPICS } from './util.js';
import { store } from './store.js';

export async function progress(root) {
  const s = store.get();
  root.innerHTML = `<h1>Your progress</h1><p class="muted">Saved in this browser only.</p>
    <div class="grid cols-3">
      <div class="card tint stat"><span class="eyebrow">Total XP</span><b>${s.xp}</b></div>
      <div class="card stat"><span class="eyebrow">Day streak</span><b>${s.streak}</b></div>
      <div class="card stat"><span class="eyebrow">Cards known</span><b>${s.known.length}</b></div>
    </div>
    <h2 style="margin-top:32px">By topic</h2>
    <div class="grid">${TOPICS.map(([k]) => { const t = s.topics[k]; const n = t ? t.ok + t.bad : 0; const p = n ? Math.round((t.ok / n) * 100) : 0;
      return `<div class="card solid"><div class="row between"><b>${esc(topicLabel(k))}</b><span class="muted">${n ? `${p}% of ${n}` : 'Not started'}</span></div><div class="bar" style="margin-top:10px"><i style="width:${p}%"></i></div></div>`; }).join('')}</div>
    <h2 style="margin-top:32px">Daily goal</h2>
    <div class="chips">${[10, 20, 30, 50, 80].map((n) => `<button class="chip" data-goal="${n}" aria-pressed="${s.goal === n}">${n} XP</button>`).join('')}</div>
    <p style="margin-top:32px"><a class="btn" href="#/learn?saved=1">Practise saved cards (${s.saved.length})</a></p>
    <p><button class="btn" id="reset">Reset progress</button></p>`;
  root.querySelectorAll('[data-goal]').forEach((b) => b.addEventListener('click', () => { store.setGoal(+b.dataset.goal); progress(root); }));
  root.querySelector('#reset').addEventListener('click', () => { if (confirm('Erase XP, streak and saved cards on this device?')) { store.reset(); progress(root); } });
}
