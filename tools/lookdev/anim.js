// node anim.js <query> <outdir> [w] [h] [frames]
const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const [q, out, w = '1280', h = '720', fr = '72'] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport: { width: +w, height: +h } });
  page.on('console', m => { if (m.type() === 'error' || m.text().startsWith('T:')) console.log('console:', m.text().slice(0, 300)); });
  page.on('pageerror', e => console.log('pageerror:', e.message));
  await page.goto(`http://127.0.0.1:8765/look2/scene.html?shot=anim&${q}&w=${w}&h=${h}&frames=${fr}`, { waitUntil: 'commit', timeout: 0 });
  await page.waitForFunction(() => window.DONE === true, null, { timeout: 900000, polling: 1000 });
  const s = +(process.env.START || 0);
  for (let i = s; i < +fr; i++) {
    const t = await page.evaluate(i => window.renderFrame(i), i);
    await page.locator('canvas').screenshot({ path: `${out}/f${String(i).padStart(3, '0')}.png` });
    console.log('frame', i, t);
  }
  await browser.close();
})();
