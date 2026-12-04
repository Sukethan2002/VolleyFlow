'use strict';
const BUILD = /*__OFFLINE_BUILD__*/null;
const base = self.registration.scope;
const PREFIX = `volleyflow-offline-${encodeURIComponent(new URL(base).pathname)}-`;
const CACHE = `${PREFIX}${BUILD.version}`;
const readyUrl = new URL('__volleyflow_offline_ready__', base).href;
const urls = new Set(BUILD.files.map((file) => new URL(file, base).href));

async function store(cache, path) {
  const url = new URL(path, base).href;
  for (let attempt = 0; attempt < 2; attempt++) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 30000);
    try {
      // Revalidate cached responses instead of redownloading startup files.
      const response = await fetch(url, { cache: 'no-cache', signal: controller.signal });
      if (!response.ok || (path !== 'index.html' &&
          /text\/html/i.test(response.headers.get('content-type') || ''))) {
        throw new Error(`Offline file unavailable: ${path} (${response.status})`);
      }
      await cache.put(url, response);
      return;
    } catch (error) {
      if (attempt === 1) throw error;
    } finally {
      clearTimeout(timer);
    }
  }
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    const queue = [...BUILD.files];
    const results = await Promise.allSettled(Array.from({ length: 3 }, async () => {
      while (queue.length) await store(cache, queue.shift());
    }));
    const failure = results.find((result) => result.status === 'rejected');
    if (failure) {
      await caches.delete(CACHE);
      throw failure.reason;
    }
    await cache.put(readyUrl, new Response(JSON.stringify({
      ready: true, version: BUILD.version, files: BUILD.files.length,
    }), { headers: { 'Content-Type': 'application/json' } }));
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    // Only replace this app's caches, after the entire new version is stored.
    // Match data in localStorage/IndexedDB is never touched.
    for (const name of await caches.keys()) {
      if (name !== CACHE && (name.startsWith(PREFIX) ||
          ['flutter-app-cache', 'flutter-app-manifest', 'flutter-temp-cache'].includes(name))) {
        await caches.delete(name);
      }
    }
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  url.search = '';
  const navigation = event.request.mode === 'navigate' && url.href.startsWith(base);
  if (!navigation && !urls.has(url.href)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const key = navigation ? new URL('index.html', base).href : url.href;
    const cached = await cache.match(key);
    if (cached) return cached;
    const response = await fetch(event.request);
    if (response.ok) await cache.put(key, response.clone());
    return response;
  })());
});

self.addEventListener('message', (event) => {
  if (event.data?.type !== 'VF_OFFLINE_STATUS') return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    const marker = await cache.match(readyUrl);
    event.ports[0]?.postMessage(marker ? await marker.json() : { ready: false });
  })());
});
