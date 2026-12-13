// Usage: node render.js jobs.json   (jobs: [{html, pdf, wpt, hpt}])
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const j of jobs) {
    await page.goto('file://' + j.html);
    await page.evaluate(() => document.fonts.ready);
    await page.pdf({
      path: j.pdf,
      width: (j.wpt / 72) + 'in',
      height: (j.hpt / 72) + 'in',
      printBackground: true,
      margin: { top: 0, right: 0, bottom: 0, left: 0 },
      pageRanges: '1',
    });
  }
  await browser.close();
})();
