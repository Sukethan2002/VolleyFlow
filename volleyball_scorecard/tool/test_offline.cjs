// Integration test: install Playwright in work/browser-check, then run node tool/test_offline.cjs.
const assert = require('node:assert/strict');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium, webkit } = require('../work/browser-check/node_modules/playwright');
const root = path.resolve(__dirname, '../build/web');
const work = path.resolve(__dirname, '../work');
function cleanupProfile(profile) {
  const resolved = path.resolve(profile);
  if (!resolved.startsWith(work + path.sep) || !path.basename(resolved).startsWith('browser-profile-')) {
    throw new Error('Unsafe browser test profile cleanup target');
  }
  if (fs.existsSync(resolved)) {
    if (fs.lstatSync(resolved).isSymbolicLink()) throw new Error('Unexpected profile link');
    fs.rmSync(resolved, { recursive: true, force: true, maxRetries: 5, retryDelay: 500 });
  }
}
const manifest = JSON.parse(fs.readFileSync(path.join(root, 'offline-assets.json')));
assert(manifest.files.some((file) => file.endsWith('roboto-regular.ttf')));
assert(!manifest.files.some((file) => file.includes('.vercel') || file.endsWith('.apk')));
let missingFont = false;
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm',
  '.json': 'application/json', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf' };
const server = http.createServer((req, res) => {
  let name = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
  const nested = name.startsWith('/nested/');
  if (name === '/seed.html') {
    res.writeHead(200, { 'Content-Type': 'text/html' });
    res.end('<html><body>Offline migration test</body></html>');
    return;
  }
  if (name.startsWith('/nested/')) name = name.substring('/nested'.length);
  if (name === '/') name = '/index.html';
  const file = path.resolve(root, `.${name}`);
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || fs.statSync(file).isDirectory() ||
      (missingFont && name.endsWith('roboto-bold.ttf'))) {
    res.writeHead(404); res.end('Not found'); return;
  }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream',
    'Cache-Control': 'no-cache' });
  if (nested && name === '/index.html') {
    res.end(fs.readFileSync(file, 'utf8').replace('<base href="/">', '<base href="/nested/">'));
    return;
  }
  fs.createReadStream(file).pipe(res);
});
async function enableSemantics(page) {
  const placeholder = page.locator('flt-semantics-placeholder');
  if (await placeholder.count()) await placeholder.evaluate((el) => el.click());
}
async function booted(page, url) {
  await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });
  await page.waitForFunction(() => !document.getElementById('startup-status'), { timeout: 60000 });
  await enableSemantics(page);
}
async function opened(page, url) {
  await booted(page, url);
  await page.getByText('Continue to toss setup', { exact: true }).waitFor();
}
async function enterTeams(page, teamA, teamB) {
  for (const [label, name] of [['Team A', teamA], ['Team B', teamB]]) {
    await page.getByRole('textbox', { name: new RegExp(label) }).click();
    await page.waitForTimeout(300); // Flutter's native editing host acquires focus asynchronously.
    await page.keyboard.type(name, { delay: 35 });
    await page.keyboard.press('Tab');
    await page.waitForTimeout(150);
  }
}
async function run(browserType, label, base) {
  const profile = path.join(work, `browser-profile-${label}-${Date.now()}`);
  const options = { headless: true, viewport: { width: 390, height: 844 }, serviceWorkers: 'allow' };
  if (browserType === chromium) {
    options.executablePath = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
    options.args = ['--enable-unsafe-swiftshader'];
  }
  let context;
  let browser;
  const external = new Set();
  const errors = [];
  async function launch() {
    if (browserType === webkit) {
      // Windows Playwright WebKit cannot write CacheStorage in a persistent
      // profile, even on a minimal non-Flutter page. Use an ephemeral context
      // for WebKit and test a new page; Chromium covers full process restarts.
      browser = await webkit.launch({ headless: true });
      context = await browser.newContext(options);
    } else {
      context = await browserType.launchPersistentContext(profile, options);
    }
    context.on('request', (request) => {
      if (/^https?:/.test(request.url()) && new URL(request.url()).origin !== new URL(base).origin) external.add(request.url());
    });
    context.on('page', (page) => page.on('pageerror', (error) => errors.push(String(error))));
    return context.pages()[0] || await context.newPage();
  }
  try {
    let page = await launch();
    await page.goto(base + 'seed.html');
    await page.evaluate(async () => {
      localStorage.setItem('vf-regression-sentinel', 'keep existing device data');
      await (await caches.open('flutter-app-cache')).put('/legacy-app-file', new Response('legacy cache'));
    });
    await opened(page, base);
    await page.waitForFunction(() => window.volleyFlowOfflineStatus() === 'ready', { timeout: 90000 });
    assert.equal(await page.evaluate(() => localStorage.getItem('vf-regression-sentinel')), 'keep existing device data');
    assert(!(await page.evaluate(() => caches.keys())).includes('flutter-app-cache'));
    // Save a real match through the UI; verify it after an offline cold start.
    await enterTeams(page, 'Offline Eagles', 'Offline Falcons');
    await page.getByText('Continue to toss setup', { exact: true }).click();
    await page.getByText('Start Set 1', { exact: true }).click();
    await page.getByText('Use rotation', { exact: false }).click();
    // Shared court rows: left P5/P4 + right P2/P1, then P6/P3 + P3/P6, then P1/P2 + P4/P5.
    const jerseys = [5, 4, 12, 11, 6, 3, 13, 16, 1, 2, 14, 15];
    for (let i = 0; i < jerseys.length; i++) {
      await page.getByRole('textbox').nth(i).click();
      await page.waitForTimeout(300);
      await page.keyboard.type(String(jerseys[i]), { delay: 35 });
      await page.keyboard.press('Tab');
      await page.waitForTimeout(150);
    }
    await page.screenshot({ path: path.join(work, `${label}-rotation-lineup.png`) });
    await page.getByText('Confirm lineup', { exact: true }).click();
    await page.getByText('+1 Point', { exact: true }).first().click();
    await page.getByRole('button', { name: /^Rotation/ }).click();
    await page.getByText('SERVING · #1', { exact: true }).waitFor();
    await page.getByText('Close', { exact: true }).click();
    await page.getByText('Stop match', { exact: true }).click();
    await page.getByRole('textbox').fill('Offline test rain');
    await page.getByText('Stop & save match', { exact: true }).click();
    await page.getByText('Match stopped', { exact: true }).waitFor();
    const saved = await page.evaluate(() => Object.fromEntries(Object.entries(localStorage)));
    assert(Object.values(saved).some((value) => value.includes('Offline test rain')));
    // SharedPreferences may wrap the stored JSON string in another JSON value.
    assert(Object.values(saved).some((value) => value.includes('initialA') && value.includes('firstServingA')));
    let previousWebKitPage;
    if (browserType === chromium) {
      // Close the process entirely, preserving only the test device profile.
      await context.close();
      page = await launch();
    } else {
      // Windows WebKit's ephemeral worker context fails after its last
      // controlled client closes. This covers a new page, not a cold restart.
      // Keep that client until the replacement loads; test real iOS separately.
      previousWebKitPage = page;
      page = await context.newPage();
    }
    await context.setOffline(true);
    await opened(page, base);
    if (previousWebKitPage) await previousWebKitPage.close();
    await page.waitForFunction(() => window.volleyFlowOfflineStatus() === 'ready', { timeout: 15000 });
    const restored = await page.evaluate(() => Object.fromEntries(Object.entries(localStorage)));
    assert.deepEqual(restored, saved, 'Offline browser restart must preserve stored matches');
    await page.getByText('Matches', { exact: true }).click();
    await page.getByText('Offline test rain', { exact: false }).waitFor();
    await page.screenshot({ path: path.join(work, `${label}-offline.png`) });
    // Reload offline, then return to scoring. Text and fonts must render again.
    await page.reload({ waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => !document.getElementById('startup-status'));
    await enableSemantics(page);
    await page.getByText('Continue to toss setup', { exact: true }).waitFor();
    await enterTeams(page, 'Offline Tigers', 'Offline Lions');
    await page.getByText('Continue to toss setup', { exact: true }).click();
    await page.getByText('Rankings', { exact: true }).click();
    await page.getByText('Save setup & leave', { exact: false }).click();
    let previous = page;
    page = await context.newPage();
    await booted(page, base);
    await previous.close();
    await page.getByRole('button', { name: 'Resume saved match', exact: true }).click();
    await page.getByText('Start Set 1', { exact: true }).click();
    await page.getByText('Continue without rotation', { exact: false }).click();
    await page.getByText('+1 Point', { exact: true }).first().click();
    await page.getByText('+1 Point', { exact: true }).first().click();
    await page.getByText('Matches', { exact: true }).click();
    await page.getByText('Save draft & leave', { exact: false }).click();
    previous = page;
    page = await context.newPage();
    await booted(page, base);
    await previous.close();
    await page.getByRole('button', { name: 'Resume saved match', exact: true }).click();
    await page.getByText('Live match', { exact: true }).waitFor();
    await page.getByText('2', { exact: true }).waitFor();
    await page.getByText('Time-out 0/2', { exact: true }).first().click();
    await page.getByText('Record time-out', { exact: true }).click();
    await page.getByText('Time-out 1/2', { exact: true }).waitFor();
    await page.getByText('Stop match', { exact: true }).click();
    await page.getByRole('textbox').fill('Saved while offline');
    await page.getByText('Stop & save match', { exact: true }).click();
    await page.getByText('Match stopped', { exact: true }).waitFor();
    await page.getByText('Matches', { exact: true }).click();
    await page.getByText('Saved while offline', { exact: false }).waitFor();
    await page.getByText('Offline test rain', { exact: false }).waitFor();
    await page.getByRole('button', { name: 'Settings', exact: true }).click();
    await page.getByText('Ready offline', { exact: true }).waitFor();
    assert.equal(external.size, 0, `Unexpected network dependencies: ${[...external].join(', ')}`);
    assert.deepEqual(errors, []);
    console.log(JSON.stringify({ browser: label,
      offlineColdStart: browserType === chromium ? 'browser restart passed' : 'not covered: Windows WebKit temporary-context limitation',
      offlineNewPage: 'passed', offlineRefresh: 'passed',
      savedMatch: 'preserved', offlineScoring: 'passed', offlineTossAndLiveDraftResume: 'passed',
      externalRequests: external.size }));
  } catch (error) {
    if (context) {
      const page = context.pages()[0];
      if (page) {
        await page.screenshot({ path: path.join(work, `${label}-failure.png`) }).catch(() => {});
        console.error((await page.locator('body').innerText().catch(() => '')).slice(0, 2500));
      }
    }
    throw error;
  } finally {
    if (context) await context.close();
    if (browser) await browser.close();
    cleanupProfile(profile);
  }
}

(async () => {
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}/`;
  try {
    if (process.env.VF_BROWSER !== 'webkit') await run(chromium, 'chromium', base);
    await run(webkit, 'webkit', base);
    // Use a fresh scoped URL and profile to verify failed downloads never report Ready.
    missingFont = true;
    const failureProfile = path.join(work, `browser-profile-failure-${Date.now()}`);
    const context = await chromium.launchPersistentContext(failureProfile, {
      headless: true, executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
      args: ['--enable-unsafe-swiftshader'], serviceWorkers: 'allow',
    });
    try {
      const page = context.pages()[0];
      await page.goto(base + 'nested/');
      await page.waitForFunction(() => window.volleyFlowOfflineStatus() === 'error', { timeout: 90000 });
      missingFont = false;
      await page.evaluate(() => window.volleyFlowRetryOffline());
      await page.waitForFunction(() => window.volleyFlowOfflineStatus() === 'ready', { timeout: 90000 });
      console.log(JSON.stringify({ failedDownload: 'not reported ready', retry: 'passed', subfolderScope: 'passed' }));
    } finally { await context.close(); cleanupProfile(failureProfile); }
  } finally { server.close(); }
})().catch((error) => { console.error(error); process.exitCode = 1; });

