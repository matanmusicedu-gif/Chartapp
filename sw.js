/* Chartapp service worker: cache-first app shell.
   Bump VERSION on every release (keep it equal to CA.version in index.html),
   otherwise installed phones keep serving the old cached files. */
const VERSION = '0.13.0';
const CACHE = 'chartapp-' + VERSION;
const SHELL = [
  './',
  './index.html',
  './manifest.json',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-maskable-512.png',
  './icons/apple-touch-icon.png',
  './icons/icon.svg',
  './fonts/figtree-latin.woff2',
  './fonts/noto-sans-hebrew.woff2',
  './fonts/nunito-latin.woff2',
  './fonts/fredoka-latin.woff2'
];

self.addEventListener('install', (e) => {
  e.waitUntil(
    caches.open(CACHE)
      .then((c) => c.addAll(SHELL.map((u) => new Request(u, { cache: 'reload' }))))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('chartapp-') && k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  const scope = new URL(self.registration.scope).pathname;
  const isShellPage = req.mode === 'navigate' && (url.pathname === scope || url.pathname === scope + 'index.html');

  if (isShellPage) {
    // The app page: always answer from cache (query strings, e.g. from a share, are ignored).
    e.respondWith(caches.match('./index.html').then((r) => r || fetch(req)));
    return;
  }

  // Everything else (icons, manifest, tests.html...): cache first, then network, caching what we fetch.
  e.respondWith(
    caches.match(req, { ignoreSearch: true }).then((hit) => hit || fetch(req).then((res) => {
      if (res.ok && res.type === 'basic') {
        const copy = res.clone();
        caches.open(CACHE).then((c) => c.put(req, copy));
      }
      return res;
    }))
  );
});
