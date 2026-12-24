// Run with: node --test tests/web/*.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { boardOf, paperTitle, byYear, secondsLeft, clock } from '../../sites/student/js/papers.js';

const site = new URL('../../sites/student/', import.meta.url);

test('a paper belongs to the board its code starts with', () => {
  assert.equal(boardOf({ exam_code: 'APPSC-AE-2023-PAPER-1-COMMON' }), 'APPSC');
  assert.equal(boardOf({ exam_code: 'apssb-cgle-2024' }), 'APSSB');
  assert.equal(boardOf({ exam_code: 'OTHER' }), '');
  assert.equal(boardOf({}), '');
});

test('a title drops the year its group already shows, and nothing else', () => {
  assert.equal(paperTitle({ title: 'General Examination (2025)', year: 2025 }), 'General Examination');
  assert.equal(paperTitle({ title: 'Vision (2020) (2025)', year: 2025 }), 'Vision (2020)');
  assert.equal(paperTitle({ title: 'Lecturer (DIET)', year: 2024 }), 'Lecturer (DIET)');
  assert.equal(paperTitle({ exam_code: 'APSSB-CGLE', year: 2024 }), 'APSSB-CGLE');
  assert.equal(paperTitle({}), 'Untitled paper');
});

test('papers are grouped by year, newest first, undated last', () => {
  const g = byYear([{ id: 1, year: 2020 }, { id: 2 }, { id: 3, year: 2025 }, { id: 4, year: 2020 }]);
  assert.deepEqual(g.map(([y, l]) => [y, l.map((t) => t.id)]),
    [['2025', [3]], ['2020', [1, 4]], ['Year not listed', [2]]]);
});

test('the exam clock follows real time, even after a long pause', () => {
  assert.equal(secondsLeft(100_000, 40_000), 60);
  assert.equal(secondsLeft(100_000, 99_100), 1);
  assert.equal(secondsLeft(100_000, 500_000), 0);
  assert.equal(clock(3661), '01:01:01');
});

test('everything the published folder points to is in it', () => {
  for (const f of ['index.html', '404.html', 'manifest.json', 'privacy.html', 'terms.html']) {
    assert.ok(existsSync(new URL(f, site)), f);
  }
  for (const i of JSON.parse(readFileSync(new URL('manifest.json', site))).icons) {
    assert.ok(existsSync(new URL(i.src, site)), i.src);
  }
  const html = readFileSync(new URL('index.html', site), 'utf8');
  for (const [, ref] of html.matchAll(/(?:href|src)="((?!https?:|data:|#)[^"]+)"/g)) {
    assert.ok(existsSync(new URL(ref, site)), ref);
  }
});

test('the student site is the one we publish', () => {
  const yml = readFileSync(new URL('../../.github/workflows/deploy-web.yml', import.meta.url), 'utf8');
  assert.match(yml, /folder:\s*sites\/student\s/);
});
