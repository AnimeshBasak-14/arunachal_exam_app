// What a paper is called, how papers are grouped, and the exam clock. No page code here.
export const BOARDS = ['APPSC', 'APSSB'];
export const boardOf = (t) => BOARDS.find((b) => String(t.exam_code ?? '').toUpperCase().startsWith(b)) ?? '';

/** The title without "(2025)" at the end when that is the paper's own year. */
export function paperTitle(t) {
  const title = String(t.title || t.exam_code || 'Untitled paper').trim();
  const end = `(${t.year})`;
  return t.year && title.endsWith(end) ? title.slice(0, -end.length).trim() : title;
}

/** [year, papers] pairs, newest first. Order inside a year is kept. */
export function byYear(tests) {
  const groups = new Map();
  for (const t of tests) {
    const y = t.year || 0;
    if (!groups.has(y)) groups.set(y, []);
    groups.get(y).push(t);
  }
  return [...groups].sort((a, b) => b[0] - a[0]).map(([y, list]) => [y ? String(y) : 'Year not listed', list]);
}

/** Counted from the end time, so a hidden tab with slow timers can't give extra time. */
export const secondsLeft = (end, now = Date.now()) => Math.max(0, Math.ceil((end - now) / 1000));
export const clock = (s) => [s / 3600, (s % 3600) / 60, s % 60].map((n) => String(Math.floor(n)).padStart(2, '0')).join(':');
