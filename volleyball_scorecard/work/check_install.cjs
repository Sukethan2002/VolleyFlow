const { readFileSync } = require('node:fs');
const { runInNewContext } = require('node:vm');
const assert = require('node:assert/strict');

async function check(ok, type, expected) {
  let clicked = false;
  let requested;
  const window = { addEventListener() {}, removeEventListener() {} };
  const context = {
    window, URL, navigator: {},
    fetch: async (url, options) => {
      requested = url.href;
      assert.equal(options.method, 'HEAD');
      return { ok, headers: { get: () => type } };
    },
    document: {
      baseURI: 'https://example.test/volleyflow/',
      body: { appendChild() {} },
      createElement: () => ({ click: () => { clicked = true; }, remove() {} }),
    },
  };
  runInNewContext(readFileSync('web/install.js', 'utf8'), context);
  assert.equal(await window.volleyFlowDownloadApk(), expected);
  assert.equal(clicked, expected);
  assert.equal(requested, 'https://example.test/volleyflow/downloads/volleyflow.apk');
}

(async () => {
  await check(true, 'application/vnd.android.package-archive', true);
  await check(true, 'application/octet-stream', true);
  await check(true, 'text/html; charset=utf-8', false);
  await check(false, 'application/octet-stream', false);
  console.log('4 download checks passed, including missing files and subfolder hosting.');
})();
