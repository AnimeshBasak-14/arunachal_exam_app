import { json, esc, TOPICS, CHEVRON } from './util.js';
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
    <section class="card stats" aria-label="Your progress">
      <div class="stat"><span class="eyebrow">Today</span><b>${s.daily.xp} / ${s.goal} XP</b><div class="bar" role="progressbar" aria-label="Today's goal" aria-valuenow="${pct}" aria-valuemin="0" aria-valuemax="100"><i style="width:${pct}%"></i></div></div>
      <div class="stat"><span class="eyebrow">Day streak</span><b>${s.streak}</b><span class="muted">${s.streak ? 'Keep it going' : 'Answer a card to begin'}</span></div>
      <div class="stat"><span class="eyebrow">Accuracy</span><b>${s.answered ? Math.round((s.right / s.answered) * 100) + '%' : '—'}</b><span class="muted">${s.answered} answered</span></div>
    </section>
    <h2 class="group">Practise by topic</h2>
    <div class="chips" style="flex-wrap:wrap;overflow:visible">${TOPICS.map(([k, l]) => `<a class="chip" href="#/learn?topic=${k}">${l}</a>`).join('')}</div>
    <h2 class="group">Article of the day</h2>
    <a class="topic-card" href="#/read/${pick.id}"><span class="eyebrow">${esc(pick.category)}</span><h3>${esc(pick.title)}</h3><p class="muted" style="margin:0">${esc(pick.subtitle)}</p></a>
    <h2 class="group">Explore</h2>
    <div class="rows">
      <a class="open-row" href="#/read"><span><b>All articles</b><small>${chapters.length} chapters of exam GK with photos and key facts.</small></span>${CHEVRON}</a>
      <a class="open-row" href="#/map"><span><b>GK map</b><small>Districts, parks, passes and rivers on a map.</small></span>${CHEVRON}</a>
      <a class="open-row" href="#/exams"><span><b>Papers and mocks</b><small>Timed practice with marking and review.</small></span>${CHEVRON}</a>
    </div>`;
}
