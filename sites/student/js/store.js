// Progress lives in this browser. It is private to the person using it.
import { dayKey } from './util.js';
const KEY = 'dawnlit.v1';
const blank = () => ({ xp: 0, streak: 0, last: '', daily: { day: '', xp: 0 }, goal: 30, known: [], saved: [], topics: {}, answered: 0, right: 0 });
let state;
try { state = { ...blank(), ...JSON.parse(localStorage.getItem(KEY) || '{}') }; } catch { state = blank(); }
const save = () => { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode */ } };
const today = () => { if (state.daily.day !== dayKey()) state.daily = { day: dayKey(), xp: 0 }; };

export const store = {
  get: () => (today(), state),
  addXp(n) {
    today();
    const wasDone = state.daily.xp >= state.goal;
    state.xp += n; state.daily.xp += n;
    if (state.last !== dayKey()) {
      const y = new Date(); y.setDate(y.getDate() - 1);
      state.streak = state.last === dayKey(y) ? state.streak + 1 : 1;
      state.last = dayKey();
    }
    save();
    return !wasDone && state.daily.xp >= state.goal;
  },
  answer(card, ok) {
    const t = (state.topics[card.t] ??= { ok: 0, bad: 0 });
    ok ? t.ok++ : t.bad++;
    state.answered++; if (ok) state.right++;
    const i = state.known.indexOf(card.id);
    if (ok && i < 0) state.known.push(card.id);
    if (!ok && i >= 0) state.known.splice(i, 1);
    save();
  },
  toggleSaved(id) {
    const i = state.saved.indexOf(id);
    i < 0 ? state.saved.push(id) : state.saved.splice(i, 1);
    save();
    return i < 0;
  },
  setGoal(n) { state.goal = n; save(); },
  reset() { state = blank(); save(); },
};
