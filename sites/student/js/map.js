import { json, esc, photoHtml, $, $$ } from './util.js';

const COLORS = { capital: '#233e42', district: '#3f6b70', heritage: '#8a6a2e', nature: '#2f6b55', border: '#a5483c', water: '#4a79a8' };

export async function mapView(root) {
  const places = await json('data/places.json');
  const kinds = [...new Map(places.map((p) => [p.kind, p.kindLabel])).entries()];
  let kind = '';
  let term = '';
  root.innerHTML = `<h1>GK map</h1><p class="muted">Places the exams ask about. Tap a marker or a name.</p>
    <div class="chips" id="kinds" style="margin-bottom:12px"><button class="chip" aria-pressed="true" data-k="">All</button>${kinds.map(([k, l]) => `<button class="chip" aria-pressed="false" data-k="${k}">${esc(l)}</button>`).join('')}</div>
    <input id="q" type="search" placeholder="Search places" aria-label="Search places" style="width:100%;max-width:340px;min-height:44px;padding:0 14px;margin-bottom:14px;border-radius:12px;border:1px solid var(--hairline);background:var(--surface-solid)">
    <div class="map-layout"><div class="place-list" id="list"></div><div id="map" role="application" aria-label="Map of Arunachal Pradesh"></div></div>`;
  if (!window.L) await new Promise((res) => { const t = setInterval(() => { if (window.L) { clearInterval(t); res(); } }, 50); setTimeout(() => { clearInterval(t); res(); }, 6000); });
  if (!window.L) { $('#map', root).innerHTML = '<p class="notice warn" style="margin:16px">The map could not load. The list still works.</p>'; }
  let map, layer; const markers = new Map();
  if (window.L) {
    map = L.map('map', { scrollWheelZoom: false }).setView([28.2, 94.5], 7);
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', { maxZoom: 18, attribution: '© OpenStreetMap contributors' }).addTo(map);
    layer = L.layerGroup().addTo(map);
  }
  const popup = (p) => `<div style="max-width:240px"><b>${esc(p.name)}</b><br><span style="color:#687070">${esc(p.kindLabel)} · ${esc(p.district)}</span><ul style="padding-left:18px;margin:8px 0 0">${p.facts.map((f) => `<li>${esc(f)}</li>`).join('')}</ul></div>`;
  function draw() {
    const shown = places.filter((p) => (!kind || p.kind === kind) && (!term || (p.name + p.district).toLowerCase().includes(term)));
    $('#list', root).innerHTML = shown.map((p, n) => `<button class="place" data-i="${places.indexOf(p)}"><b>${esc(p.name)}</b><br><span class="muted" style="font-size:.85rem">${esc(p.kindLabel)} · ${esc(p.district)}</span></button>`).join('') || '<p class="muted">No places match.</p>';
    if (map) {
      layer.clearLayers(); markers.clear();
      for (const p of shown) {
        const m = L.circleMarker([p.lat, p.lng], { radius: 7, color: '#fff', weight: 2, fillColor: COLORS[p.kind] || '#233e42', fillOpacity: 1 }).bindPopup(popup(p)).addTo(layer);
        markers.set(places.indexOf(p), m);
      }
    }
    $$('.place', root).forEach((b) => b.addEventListener('click', () => {
      const p = places[+b.dataset.i];
      $$('.place', root).forEach((x) => x.classList.toggle('on', x === b));
      if (map) { map.setView([p.lat, p.lng], 10); markers.get(+b.dataset.i)?.openPopup(); }
    }));
  }
  $('#kinds', root).addEventListener('click', (e) => {
    const b = e.target.closest('[data-k]'); if (!b) return;
    kind = b.dataset.k; $$('#kinds .chip', root).forEach((x) => x.setAttribute('aria-pressed', x === b)); draw();
  });
  $('#q', root).addEventListener('input', (e) => { term = e.target.value.trim().toLowerCase(); draw(); });
  draw();
  return () => map?.remove();
}
