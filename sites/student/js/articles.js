import { json, esc, topicLabel } from './util.js';

export async function articles(root) {
  const chapters = await json('data/chapters.json');
  const groups = {};
  for (const c of chapters) (groups[c.category] ??= []).push(c);
  root.innerHTML = `<h1>Articles</h1><p class="muted">Short chapters for each exam topic. Read one, then practise questions from that article only.</p>
    ${Object.entries(groups).map(([cat, list]) => `<h2 style="margin-top:28px">${esc(cat)}</h2><div class="grid cols-2">${list.map((c) => `
      <a class="topic-card" href="#/read/${c.id}"><span class="eyebrow">${esc(topicLabel(c.topic))}</span><h3>${esc(c.title)}</h3><p class="muted" style="margin:0">${esc(c.subtitle)}</p></a>`).join('')}</div>`).join('')}`;
}

export async function article(root, id) {
  const c = (await json('data/chapters.json')).find((x) => x.id === id);
  if (!c) { root.innerHTML = '<h1>Article not found</h1><p><a href="#/read">All articles</a></p>'; return; }
  const keys = c.keyFacts[0] ? Object.keys(c.keyFacts[0]) : [];
  root.innerHTML = `
    <p><a href="#/read">← All articles</a></p>
    <span class="eyebrow">${esc(c.category)}</span><h1>${esc(c.title)}</h1>
    <p class="muted">${esc(c.subtitle)}</p>
    <div class="row" style="margin-bottom:24px"><a class="btn primary" href="#/learn?chapter=${c.id}">Practise this article</a></div>
    <h2>Key points</h2>
    <ul class="facts card solid">${c.highlights.map((h) => `<li>${esc(h)}</li>`).join('')}</ul>
    ${c.keyFacts.length ? `<h2 style="margin-top:32px">Key facts</h2><div class="table-wrap"><table class="kf"><thead><tr>${keys.map((k) => `<th>${esc(k)}</th>`).join('')}</tr></thead><tbody>${c.keyFacts.map((r) => `<tr>${keys.map((k) => `<td>${esc(r[k] ?? '')}</td>`).join('')}</tr>`).join('')}</tbody></table></div>` : ''}
    ${c.photos.length ? `<h2 style="margin-top:32px">Photos</h2><div class="gallery">${c.photos.map((p) => `<figure><a href="${esc(p.url)}" target="_blank" rel="noopener"><img src="${esc(p.url)}" alt="${esc(p.caption)}" loading="lazy" decoding="async"></a><figcaption>${esc(p.caption)}<small>${esc(p.credit)}</small></figcaption></figure>`).join('')}</div>` : ''}
    <div class="row" style="margin-top:32px"><a class="btn primary" href="#/learn?chapter=${c.id}">Practise this article</a></div>`;
}
