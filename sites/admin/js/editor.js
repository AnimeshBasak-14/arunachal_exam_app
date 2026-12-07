import { api } from './api.js';
import { esc, $, $$, toast, modal, STATUSES, FLAG_REASONS, badge } from './util.js';

const LETTERS = ['a', 'b', 'c', 'd'];

const optText = (o) => (typeof o === 'object' && o ? String(o.text ?? o.value ?? '') : String(o ?? ''));

/**
 * Opens the editor for one question. Only fields that exist on the row are sent back,
 * so it keeps working if the table has fewer columns than the app's newer builds.
 */
export async function openEditor(id, onChange = () => {}) {
  const { data } = await api(`questions?id=eq.${encodeURIComponent(id)}&select=*,tests(exam_code,year,paper_type,title),question_groups(*)`);
  const row = data?.[0];
  if (!row) { toast('That question no longer exists'); onChange(); return; }
  const has = (k) => k in row;
  const opts = Array.isArray(row.options) ? row.options : [];
  // The bank keeps the key in correct_answer (and sometimes correct_option); read either, write both.
  const correct = String(row.correct_option || row.correct_answer || '').toLowerCase().replace(/[^a-d]/g, '')[0] || '';
  const explKey = has('explanation') ? 'explanation' : has('solution') ? 'solution' : 'explanation';
  const t = row.tests || {};
  const g = row.question_groups;

  modal((box, close) => {
    box.innerHTML = `<div class="row between"><div><span class="eyebrow">${esc(t.exam_code || '')} ${esc(t.year || '')} ${esc(t.paper_type || '')}</span><h2 style="margin:0">Question ${esc(row.question_number ?? row.order_index ?? '')}</h2></div>${badge(row.review_status)}</div>
      ${t.title ? `<p class="muted" style="margin:2px 0 14px">${esc(t.title)}</p>` : ''}
      ${g && (g.passage_text || g.direction_text || g.instructions) ? `<div class="passage" style="max-height:160px;overflow:auto">${esc([g.title, g.direction_text || g.instructions, g.passage_text].filter(Boolean).join('\n\n'))}</div>` : ''}
      <form id="ef" novalidate>
        <label class="field"><span>Question</span><textarea class="in" name="text" rows="4">${esc(row.question_text)}</textarea></label>
        ${row.image_url || row.question_image_url ? `<p><img src="${esc(row.image_url || row.question_image_url)}" alt="" style="max-width:100%;max-height:220px;border-radius:12px"></p>` : ''}
        <div class="two">${LETTERS.map((k, i) => `<label class="field"><span>Option ${k.toUpperCase()}</span><input class="in" name="o${i}" value="${esc(optText(opts[i]))}"></label>`).join('')}</div>
        <div class="two">
          <label class="field"><span>Correct answer</span><select class="in" name="correct"><option value="">Not set</option>${LETTERS.map((k) => `<option value="${k}" ${correct === k ? 'selected' : ''}>${k.toUpperCase()}</option>`).join('')}</select></label>
          ${has('review_status') ? `<label class="field"><span>Status</span><select class="in" name="status">${STATUSES.map((s) => `<option ${((row.review_status || 'unreviewed') === s) ? 'selected' : ''}>${s}</option>`).join('')}</select></label>` : ''}
          ${has('subject') ? `<label class="field"><span>Subject</span><input class="in" name="subject" value="${esc(row.subject)}"></label>` : ''}
          ${has('topic') ? `<label class="field"><span>Topic</span><input class="in" name="topic" value="${esc(row.topic)}"></label>` : ''}
          ${has('difficulty') ? `<label class="field"><span>Difficulty</span><input class="in" name="difficulty" value="${esc(row.difficulty)}"></label>` : ''}
        </div>
        <label class="field"><span>Explanation</span><textarea class="in" name="expl" rows="3">${esc(row[explKey])}</textarea></label>
        ${has('admin_notes') ? `<label class="field"><span>Admin notes</span><textarea class="in" name="notes" rows="2">${esc(row.admin_notes)}</textarea></label>` : ''}
        ${Array.isArray(row.flag_reasons) && row.flag_reasons.length ? `<p class="notice warn">Flagged: ${esc(row.flag_reasons.join(', '))}</p>` : ''}
        <p class="err" id="ee" role="alert"></p>
        <div class="row between" style="margin-top:6px">
          <span class="row"><button type="button" class="btn danger sm" id="del">Delete</button><button type="button" class="btn sm" id="flag">Flag…</button></span>
          <span class="row"><button type="button" class="btn sm" id="cancel">Close</button><button type="button" class="btn sm" id="save">Save</button><button type="button" class="btn primary sm" id="approve">Save and approve</button></span>
        </div>
      </form>`;

    const f = $('#ef', box);
    const err = (m) => { $('#ee', box).textContent = m; };
    const busy = (on) => $$('button', box).forEach((b) => { b.disabled = on; });

    const patchBody = (extra = {}) => {
      const body = {};
      body.question_text = f.text.value.trim();
      body.options = LETTERS.map((k, i) => {
        const prev = opts[i];
        const text = f[`o${i}`].value.trim();
        if (typeof prev === 'string') return text;
        const o = { ...(prev || {}), text };
        if (!('id' in o) && !('key' in o)) o.id = k;
        return o;
      }).filter((o, i) => optText(o) || i < opts.length);
      body.correct_option = f.correct.value || null;
      body.correct_answer = f.correct.value || '';
      body[explKey] = f.expl.value.trim();
      if (f.status) body.review_status = f.status.value;
      for (const k of ['subject', 'topic', 'difficulty']) if (f[k]) body[k] = f[k].value.trim() || null;
      if (f.notes) body.admin_notes = f.notes.value.trim() || null;
      return { ...body, ...extra };
    };
    const validate = () => {
      if (!f.text.value.trim()) return 'The question text cannot be empty.';
      if (LETTERS.filter((_, i) => f[`o${i}`].value.trim()).length < 2) return 'A question needs at least two options.';
      return '';
    };
    const save = async (extra) => {
      const m = validate(); if (m) { err(m); return false; }
      err(''); busy(true);
      try {
        const body = patchBody(extra);
        for (const k of Object.keys(body)) if (!has(k)) delete body[k];
        await api(`questions?id=eq.${encodeURIComponent(id)}`, { method: 'PATCH', body });
        return true;
      } catch (e) { err(e.message); return false; } finally { busy(false); }
    };

    $('#cancel', box).onclick = close;
    $('#save', box).onclick = async () => { if (await save()) { toast('Saved'); close(); onChange(); } };
    $('#approve', box).onclick = async () => { if (await save({ review_status: 'approved', ...(has('flag_reasons') ? { flag_reasons: [] } : {}) })) { toast('Saved and approved'); close(); onChange(); } };
    $('#del', box).onclick = async () => {
      if (!confirm('Delete this question permanently? This cannot be undone.')) return;
      busy(true);
      try { await api(`question_flags?question_id=eq.${encodeURIComponent(id)}`, { method: 'DELETE' }); await api(`questions?id=eq.${encodeURIComponent(id)}`, { method: 'DELETE' }); toast('Question deleted'); close(); onChange(); }
      catch (e) { err(e.message); busy(false); }
    };
    $('#flag', box).onclick = () => {
      const bar = document.createElement('div');
      bar.className = 'row'; bar.style.marginTop = '10px';
      bar.innerHTML = `<select class="in" style="flex:1" id="fr">${FLAG_REASONS.map((r) => `<option>${esc(r)}</option>`).join('')}</select><input class="in" style="flex:2" id="fn" placeholder="Note (optional)"><button type="button" class="btn danger sm" id="fgo">Flag it</button>`;
      $('#flag', box).replaceWith(bar);
      $('#fgo', box).onclick = async () => {
        busy(true);
        try {
          const reason = $('#fr', box).value;
          await api(`questions?id=eq.${encodeURIComponent(id)}`, { method: 'PATCH', body: { review_status: 'flagged', flag_reasons: [reason] } });
          await api('question_flags', { method: 'POST', body: { question_id: row.id, issue_type: reason, notes: $('#fn', box).value.trim() || 'Flagged from the admin portal' } }).catch(() => {});
          toast('Flagged'); close(); onChange();
        } catch (e) { err(e.message); busy(false); }
      };
    };
  });
}
