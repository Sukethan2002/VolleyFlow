const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const events = new Map();
const timers = [];
let registrations = 0;
const worker = { postMessage(message, ports) {
  ports[0].owner.onmessage({ data: { ready: true } });
} };
const registration = { active: worker, addEventListener() {} };
const window = {
  isSecureContext: true,
  addEventListener(name, callback) { events.set(name, callback); },
};
const navigator = { serviceWorker: {
  async getRegistration() { return null; },
  async register() { registrations++; return registration; },
  addEventListener() {},
} };
class Channel {
  constructor() {
    this.port1 = { close() {} };
    this.port2 = { owner: this.port1 };
  }
}
vm.runInNewContext(fs.readFileSync('web/offline.js', 'utf8'), {
  window, navigator, document: { baseURI: 'https://example.test/', getElementById() { return null; } },
  setTimeout(callback, delay) { timers.push({ callback, delay }); return timers.length; },
  clearTimeout() {}, URL, MessageChannel: Channel, console,
});
(async () => {
  assert.equal(registrations, 0, 'No offline downloads during Flutter startup');
  await window.volleyFlowRetryOffline();
  await events.get('online')();
  assert.equal(registrations, 0, 'Retry/online events must not compete with first load');
  events.get('volleyflow-app-ready')();
  assert.equal(registrations, 0, 'First frame gets priority');
  const deferred = timers.find((timer) => timer.delay === 500);
  assert(deferred);
  await deferred.callback();
  assert.equal(registrations, 1, 'Offline registration starts after the app opens');
  const bootstrap = fs.readFileSync('web/flutter_bootstrap.js', 'utf8');
  assert(bootstrap.indexOf('await appRunner.runApp()') < bootstrap.indexOf("new Event('volleyflow-app-ready')"));
  assert(bootstrap.includes('await window.volleyFlowFinishStartup?.()'));
  console.log('Passed: first-page priority, deferred offline registration and retry gating.');
})().catch((error) => { console.error(error); process.exitCode = 1; });
