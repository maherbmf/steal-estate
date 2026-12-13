// node shoot.js <query> <out.png> [w] [h]
const { chromium } = require('playwright');
(async () => {
  const [q, out, w = '3200', h = '1800'] = process.argv.slice(2);
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport: { width: +w, height: +h } });
  page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning' || m.text().startsWith('T:')) console.log('console:', m.text().slice(0, 300)); });
  page.on('pageerror', e => console.log('pageerror:', e.message));
  const t0 = Date.now();
  await page.goto(`http://127.0.0.1:8765/look2/scene.html?${q}&w=${w}&h=${h}`, { waitUntil: 'commit', timeout: 0 });
  await page.waitForFunction(() => window.DONE === true, null, { timeout: 900000, polling: 1000 });
  await page.locator('canvas').screenshot({ path: out });
  console.log('time', ((Date.now() - t0) / 1000).toFixed(1) + 's');
  await browser.close();
})();
