import { json, esc, TOPICS } from './util.js';
import { store } from './store.js';

export async function home(root) {
  const s = store.get();
  const chapters = await json('data/chapters.json');
  const pct = Math.min(100, Math.round((s.daily.xp / s.goal) * 100));
  const feature = chapters.filter((c) => c.topic === 'arunachal');
  const pick = feature[new Date().getDate() % feature.length];
  root.innerHTML = `
    <section class="hero">
      <p class="eyebrow" style="color:var(--chrome-muted)">Land of the Dawn-lit Mountains</p>
      <h1>Practise a little every day.</h1>
      <p>Arunachal Pradesh GK, polity, history and English, with previous year papers and mock tests for APPSC and APSSB exams.</p>
      <div class="row"><a class="btn primary" href="#/learn">Start practising</a><a class="btn" href="#/exams">Previous papers</a></div>
    </section>
    <section class="grid cols-3" aria-label="Your progress">
      <div class="card tint stat"><span class="eyebrow">Today</span><b>${s.daily.xp} / ${s.goal} XP</b><div class="bar" role="progressbar" aria-label="Today's goal" aria-valuenow="${pct}" aria-valuemin="0" aria-valuemax="100"><i style="width:${pct}%"></i></div></div>
      <div class="card stat"><span class="eyebrow">Day streak</span><b>${s.streak}</b><span class="muted">${s.streak ? 'Keep it going' : 'Answer a card to begin'}</span></div>
      <div class="card stat"><span class="eyebrow">Accuracy</span><b>${s.answered ? Math.round((s.right / s.answered) * 100) + '%' : '—'}</b><span class="muted">${s.answered} answered</span></div>
    </section>
    <h2 style="margin-top:36px">Practise by topic</h2>
    <div class="chips" style="flex-wrap:wrap;overflow:visible">${TOPICS.map(([k, l]) => `<a class="chip" href="#/learn?topic=${k}">${l}</a>`).join('')}</div>
    <h2 style="margin-top:36px">Article of the day</h2>
    <a class="topic-card" href="#/read/${pick.id}"><span class="eyebrow">${esc(pick.category)}</span><h3>${esc(pick.title)}</h3><p class="muted" style="margin:0">${esc(pick.subtitle)}</p></a>
    <h2 style="margin-top:36px">Explore</h2>
    <div class="grid cols-3">
      <a class="topic-card" href="#/read"><h3>All articles</h3><p class="muted" style="margin:0">${chapters.length} chapters of exam GK with photos and key facts.</p></a>
      <a class="topic-card" href="#/map"><h3>GK map</h3><p class="muted" style="margin:0">Districts, parks, passes and rivers on a map.</p></a>
      <a class="topic-card" href="#/exams"><h3>Papers and mocks</h3><p class="muted" style="margin:0">Timed practice with marking and review.</p></a>
    </div>`;
}
