/* ============================================================================
 * SESKOMP VIRTUAL OFFICE — Service Worker (sw.js)
 * Dibangunkan oleh Ustaz Nasarudin bin Musa, PK Pentadbiran SK Serting Hilir Kompleks
 * Strategi: Offline-First App Shell Caching + Network-First untuk API
 * ============================================================================ */

const CACHE_VERSION = 'seskomp-vo-v3';

const SUPABASE_CONFIG = {
  url: 'https://igqhtnqbbeskbzksrtkj.supabase.co',
  publishableKey: 'sb_publishable_GfqjAgYGrwaq9k1kRGeCHg_hyQ3Lfqp'
};

const APP_SHELL_FILES = [
  '/',
  '/index.html',
  '/bilik-opr-suria.html',
  '/bilik-mesyuarat-jane.html',
  '/bilik-akaun-sofie.html',
  '/bilik-tugas-khas-maya.html',
  '/ai-command-centre.html',
  '/seskomp-supabase.js',
  '/manifest.json'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_VERSION)
      .then((cache) => cache.addAll(APP_SHELL_FILES))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) =>
        Promise.all(
          keys
            .filter((key) => key !== CACHE_VERSION)
            .map((oldKey) => caches.delete(oldKey))
        )
      )
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);

  if (url.hostname === new URL(SUPABASE_CONFIG.url).hostname) {
    event.respondWith(fetch(req));
    return;
  }

  if (url.pathname.startsWith('/api/')) {
    event.respondWith(
      fetch(req).catch(() =>
        new Response(
          JSON.stringify({
            ok: false,
            offline: true,
            message: 'Tiada sambungan internet. Operasi disimpan dalam queue tempatan (IndexedDB).'
          }),
          {
            status: 503,
            headers: { 'Content-Type': 'application/json; charset=utf-8' }
          }
        )
      )
    );
    return;
  }

  event.respondWith(
    caches.match(req).then((cachedResponse) => {
      const networkFetch = fetch(req)
        .then((networkResponse) => {
          if (
            networkResponse &&
            networkResponse.status === 200 &&
            url.origin === self.location.origin
          ) {
            const clone = networkResponse.clone();
            caches.open(CACHE_VERSION).then((cache) => cache.put(req, clone));
          }
          return networkResponse;
        })
        .catch(() => cachedResponse);

      return cachedResponse || networkFetch;
    })
  );
});

self.addEventListener('sync', (event) => {
  if (event.tag === 'seskomp-sync-queue') {
    event.waitUntil(
      self.clients.matchAll({ includeUncontrolled: true }).then((clients) => {
        clients.forEach((client) => {
          client.postMessage({ type: 'TRIGGER_INDEXEDDB_SYNC' });
        });
      })
    );
  }
});