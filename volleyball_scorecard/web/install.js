let volleyFlowInstalledThisSession = false;
const volleyFlowStandalone = window.matchMedia?.('(display-mode: standalone)');
window.addEventListener('appinstalled', () => { volleyFlowInstalledThisSession = true; });
window.volleyFlowIsInstalled = () => Boolean(volleyFlowInstalledThisSession ||
  volleyFlowStandalone?.matches || window.navigator?.standalone);
window.volleyFlowWatchInstallation = (listener) => {
  window.addEventListener('appinstalled', listener);
  if (volleyFlowStandalone?.addEventListener) volleyFlowStandalone.addEventListener('change', listener);
  else volleyFlowStandalone?.addListener?.(listener);
};
window.volleyFlowUnwatchInstallation = (listener) => {
  window.removeEventListener('appinstalled', listener);
  if (volleyFlowStandalone?.removeEventListener) volleyFlowStandalone.removeEventListener('change', listener);
  else volleyFlowStandalone?.removeListener?.(listener);
};

// Resolve relative to the app base so hosting under a subfolder also works.
window.volleyFlowDownloadApk = async function () {
  const url = new URL('downloads/volleyflow.apk', document.baseURI);
  const response = await fetch(url, { method: 'HEAD', cache: 'no-store' });
  // Static hosts may return index.html with HTTP 200 for missing files.
  if (!response.ok || /text\/html/i.test(response.headers.get('content-type') || '')) {
    return false;
  }
  const link = document.createElement('a');
  link.href = url.href;
  link.download = 'VolleyFlow.apk';
  document.body.appendChild(link);
  link.click();
  link.remove();
  return true;
};

// The production build includes Flutter's offline worker. Download all of the
// app assets after activation, rather than only the screens visited so far.
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.ready.then((registration) => {
    registration.active?.postMessage('downloadOffline');
  }).catch(() => { /* Installation can still be retried on the next visit. */ });
}
