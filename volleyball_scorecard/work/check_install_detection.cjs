const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const assert = require('node:assert/strict');
const events = new Map();
const modeEvents = new Set();
const media = {matches: false, addEventListener: (_, f) => modeEvents.add(f), removeEventListener: (_, f) => modeEvents.delete(f)};
const window = {navigator: {}, matchMedia: () => media,
  addEventListener(name, f) { if (!events.has(name)) events.set(name, new Set()); events.get(name).add(f); },
  removeEventListener(name, f) { events.get(name)?.delete(f); },
};
runInNewContext(readFileSync('web/install.js', 'utf8'), {window, navigator: {}});
assert.equal(window.volleyFlowIsInstalled(), false);
window.navigator.standalone = true;
assert.equal(window.volleyFlowIsInstalled(), true);
window.navigator.standalone = false;
let changes = 0;
const listener = () => changes++;
window.volleyFlowWatchInstallation(listener);
media.matches = true;
for (const f of modeEvents) f();
assert.equal(window.volleyFlowIsInstalled(), true);
assert.equal(changes, 1);
window.volleyFlowUnwatchInstallation(listener);
media.matches = false;
for (const f of modeEvents) f();
assert.equal(changes, 1);
assert.equal(window.volleyFlowIsInstalled(), false);
for (const f of events.get('appinstalled')) f();
assert.equal(window.volleyFlowIsInstalled(), true);
assert.equal(changes, 1);
console.log('Install detection passed: browser, iPhone standalone, display mode, appinstalled and listener cleanup.');
