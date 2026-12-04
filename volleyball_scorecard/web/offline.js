(() => {
  const listeners = new Set();
  let state = 'preparing';
  let registration;
  let retrying = false;
  let appReady = false;
  function update(value) {
    state = value;
    for (const listener of listeners) listener();
  }
  window.volleyFlowOfflineStatus = () => state;
  window.volleyFlowWatchOffline = (listener) => listeners.add(listener);
  window.volleyFlowUnwatchOffline = (listener) => listeners.delete(listener);
  window.volleyFlowStartupFailed = (error) => {
    console.error('VolleyFlow startup failed', error);
    const message = document.getElementById('startup-message');
    if (message) message.textContent = 'Unable to open the app. Connect once to finish downloading, then try again.';
    document.getElementById('startup-retry')?.removeAttribute('hidden');
  };
  // Show an actionable message if the entrypoint itself cannot download.
  setTimeout(() => {
    if (document.getElementById('startup-status')) {
      window.volleyFlowStartupFailed('Startup has not completed');
    }
  }, 45000);

  async function check(worker) {
    if (!worker) return false;
    return new Promise((resolve) => {
      const channel = new MessageChannel();
      const timer = setTimeout(() => { channel.port1.close(); resolve(false); }, 4000);
      channel.port1.onmessage = (event) => {
        clearTimeout(timer);
        channel.port1.close();
        resolve(event.data?.ready === true);
      };
      worker.postMessage({ type: 'VF_OFFLINE_STATUS' }, [channel.port2]);
    });
  }
  async function refreshStatus() {
    if (await check(registration?.active)) update('ready');
  }
  function watch(worker) {
    if (!worker) return;
    worker.addEventListener('statechange', async () => {
      if (worker.state === 'activated') await refreshStatus();
      if (worker.state === 'redundant' && state !== 'ready') update('error');
    });
  }
  async function prepare() {
    if (!appReady) return;
    if (retrying) return;
    if (!('serviceWorker' in navigator) || !window.isSecureContext) {
      update('unsupported');
      return;
    }
    retrying = true;
    try {
      const scope = new URL('./', document.baseURI);
      registration = await navigator.serviceWorker.getRegistration(scope.href);
      await refreshStatus();
      if (state !== 'ready') update('preparing');
      registration = await navigator.serviceWorker.register(
        new URL('flutter_service_worker.js', scope).href,
        { scope: scope.href, updateViaCache: 'none' },
      );
      watch(registration.installing);
      registration.addEventListener('updatefound', () => watch(registration.installing));
      await refreshStatus();
    } catch (error) {
      console.warn('Offline preparation incomplete', error);
      if (state !== 'ready') update('error');
    } finally {
      retrying = false;
    }
  }
  window.volleyFlowRetryOffline = prepare;
  navigator.serviceWorker?.addEventListener('controllerchange', () => refreshStatus());
  window.addEventListener('online', prepare);
  window.addEventListener('volleyflow-app-ready', () => {
    appReady = true;
    // Allow the first rendered page and its loading-overlay fade to finish.
    setTimeout(prepare, 500);
  }, { once: true });
})();
