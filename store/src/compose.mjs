// Builds the Play Store images from the app captures in this folder.
//   npm i playwright && npx playwright install chromium && node compose.mjs
import { createRequire } from 'node:module';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { readFileSync } from 'node:fs';
import path from 'node:path';
const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(process.env.PW_FROM ?? here, 'x.js'));
const { chromium } = require('playwright');
const root = path.join(here, '..', '..');
const data = (f, type) => `data:${type};base64,${readFileSync(path.join(root, f)).toString('base64')}`;
const font = (fam, file, w) => `@font-face{font-family:${fam};font-weight:${w};src:url(${data('assets/google_fonts/' + file, 'font/ttf')})}`;
const css = font('Play', 'PlayfairDisplay-SemiBold.ttf', 600) + font('Inter', 'Inter-Regular.ttf', 400) + font('Inter', 'Inter-Medium.ttf', 500)
  + '*{box-sizing:border-box;margin:0}body{font-family:Inter;-webkit-font-smoothing:antialiased}h1{font-family:Play;font-weight:600;letter-spacing:-.01em}';
const mark = (c, s) => `<svg width="${s}" height="${s}" viewBox="0 0 64 64"><circle cx="47" cy="12" r="4.6" fill="${c}"/><path d="M11 27H19L30 14L41 27H53L11 53H53" fill="none" stroke="${c}" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
const phone = (n, w) => `<img src="${data(`store/src/${n}.png`, 'image/png')}" style="width:${w}px;border-radius:${w * 0.065}px;border:${Math.round(w * 0.016)}px solid #010101;display:block;box-shadow:0 30px 70px rgba(1,1,1,.28)">`;

const shots = [
  ['home', 'Know what to do today', 'Your exam countdown, a daily target and one question to solve.', '#D2DDD4', '#010101'],
  ['test', 'Sit the paper like the real one', 'Timed tests with negative marking, review flags and a question palette.', '#233E42', '#F0F4F8'],
  ['study', 'See why an answer is right', 'Study mode shows the key straight away, with an explanation where there is one.', '#F0F4F8', '#010101'],
  ['learn', 'Revise in spare minutes', 'Short quiz cards on Arunachal, polity, history, English and more.', '#D2DDD4', '#010101'],
  ['syllabus', 'Tick off the syllabus', 'The topics for your APPSC or APSSB exam, in one list you can check off.', '#233E42', '#F0F4F8'],
];
const b = await chromium.launch();
const page = await b.newPage();
const out = async (name, w, h, body) => {
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(`<style>${css}</style>${body}`);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(here, '..', 'images', name) });
};
for (const [i, [n, t, d, bg, ink]] of shots.entries()) {
  await out(`${i + 1}-${n}.png`, 1080, 1920, `<body style="background:${bg};color:${ink};height:1920px;overflow:hidden;padding:96px 84px 0">
    <h1 style="font-size:84px;line-height:1.1;text-wrap:balance">${t}</h1>
    <p style="font-size:36px;line-height:1.45;margin-top:26px;opacity:.82;max-width:860px">${d}</p>
    <div style="margin-top:72px;display:flex;justify-content:center">${phone(n, 800)}</div></body>`);
}
const banner = (w, h, k) => `<body style="background:#233E42;color:#F0F4F8;width:${w}px;height:${h}px;overflow:hidden;position:relative">
  <div style="position:absolute;left:${64 * k}px;top:0;bottom:0;width:${540 * k}px;display:flex;flex-direction:column;justify-content:center">
    <div style="display:flex;align-items:center;gap:${14 * k}px">${mark('#D2DDD4', 54 * k)}<h1 style="font-size:${46 * k}px">Dawnlit</h1></div>
    <h1 style="font-size:${50 * k}px;line-height:1.14;margin-top:${30 * k}px">Prepare with calm. Perform with clarity.</h1>
    <p style="font-size:${21 * k}px;line-height:1.5;margin-top:${20 * k}px;opacity:.85;max-width:${440 * k}px">Papers, mock tests and Arunachal GK for APPSC and APSSB exams.</p>
  </div>
  <div style="position:absolute;right:${56 * k}px;top:${62 * k}px;display:flex;gap:${22 * k}px">${phone('home', 196 * k)}<div style="margin-top:${58 * k}px">${phone('study', 196 * k)}</div></div></body>`;
await out('feature-graphic.png', 1024, 500, banner(1024, 500, 1));
await page.setViewportSize({ width: 1200, height: 630 });
await page.setContent(`<style>${css}</style>${banner(1200, 630, 1.18)}`);
await page.evaluate(() => document.fonts.ready);
await page.screenshot({ path: path.join(root, 'sites/student/og.png') });
await page.setViewportSize({ width: 512, height: 512 });
await page.setContent(`<body style="margin:0"><img src="${data('brand/zap_app_icon_square.svg', 'image/svg+xml')}" width="512" height="512"></body>`);
await page.screenshot({ path: path.join(here, '..', 'images', 'icon-512.png') });
await b.close();
