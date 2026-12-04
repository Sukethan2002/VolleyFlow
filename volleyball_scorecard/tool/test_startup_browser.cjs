// Prove the app is usable while an offline-only file is deliberately withheld.
const assert = require('node:assert/strict');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('../work/browser-check/node_modules/playwright');
const root = path.resolve(__dirname, '../build/web');
let release;
let requested;
const blocked = new Promise((resolve) => { requested = resolve; });
const types = { '.html': 'text/html', '.js': 'application/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.ttf': 'font/ttf', '.otf': 'font/otf', '.png': 'image/png' };
const server = http.createServer(async (req, res) => {
  const name = new URL(req.url, 'http://localhost').pathname;
  const file = path.resolve(root, '.' + (name === '/' ? '/index.html' : name));
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    res.writeHead(404); res.end(); return;
  }
  if (name === '/assets/NOTICES') {
    await new Promise((resolve) => { release = resolve; requested(); });
  }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);
});
(async () => {
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  let browser;
  try {
    browser = await chromium.launch({ headless: true,
      executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
      args: ['--enable-unsafe-swiftshader'] });
    const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
    await page.goto(`http://127.0.0.1:${server.address().port}/`);
    await page.waitForFunction(() => !document.getElementById('startup-status'));
    await page.locator('flt-semantics-placeholder').evaluate((el) => el.click());
    await page.getByText('Continue to toss setup', { exact: true }).waitFor();
    await Promise.race([blocked, new Promise((_, reject) => {
      const timer = setTimeout(() => reject(new Error('Offline preparation did not start')), 20000);
      timer.unref();
    })]);
    assert.equal(await page.evaluate(() => window.volleyFlowOfflineStatus()), 'preparing');
    for (const [label, value] of [['Team A', 'Fast Eagles'], ['Team B', 'Fast Falcons']]) {
      await page.getByRole('textbox', { name: new RegExp(label) }).click();
      await page.waitForTimeout(300);
      await page.keyboard.type(value, { delay: 35 });
      await page.keyboard.press('Tab');
      await page.waitForTimeout(150);
    }
    await page.getByText('Continue to toss setup', { exact: true }).click();
    await page.getByText('Start Set 1', { exact: true }).waitFor();
    assert.equal(await page.evaluate(() => window.volleyFlowOfflineStatus()), 'preparing');
    release();
    await page.waitForFunction(() => window.volleyFlowOfflineStatus() === 'ready');
    await page.getByText('Start Set 1', { exact: true }).waitFor();
    console.log(JSON.stringify({ firstPageBeforeFullDownload: 'passed',
      usableWhilePreparing: 'passed', setupPreservedOnActivation: 'passed' }));
  } finally {
    release?.();
    if (browser) await browser.close();
    server.closeAllConnections();
    server.close();
  }
})().catch((error) => { console.error(error); process.exitCode = 1; });
