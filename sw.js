const CACHE = 'peakmomentum-v28';
const ASSETS = [
  '/',
  '/app.html',
  '/manifest.json',
  '/icon-192.png',
  '/icon-512.png',
  '/sw.js',
  '/css/styles.css',
  '/js/app.js',
  '/pages/habits.html',
  '/pages/performance.html',
  '/pages/focus.html',
  '/pages/coach.html',
  '/pages/journal.html',
  '/pages/breathing.html',
  '/pages/add.html',
  '/pages/achievements.html',
  '/pages/settings.html',
  '/pages/tracking.html'
];

self.addEventListener('install', e => {
  e.waitUntil(
    caches.open(CACHE).then(c =>
      // Cache each asset individually so one failure doesn't break the whole install
      Promise.all(
        ASSETS.map(url =>
          c.add(url).catch(err => console.warn('[SW] Failed to cache:', url, err))
        )
      )
    )
  );
  self.skipWaiting();
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys =>
    Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))
  ));
  self.clients.claim();
});

self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;

  if (e.request.mode === 'navigate') {
    e.respondWith(
      fetch(e.request)
        .then(response => {
          const copy = response.clone();
          caches.open(CACHE).then(cache => cache.put('/app.html', copy));
          return response;
        })
        .catch(() => caches.match(e.request).then(cached => cached || caches.match('/app.html')))
    );
    return;
  }

  e.respondWith(
    caches.match(e.request).then(cached => {
      if (cached) return cached;
      return fetch(e.request).then(response => {
        if (!response || response.status !== 200 || response.type !== 'basic') {
          return response;
        }
        const copy = response.clone();
        caches.open(CACHE).then(cache => cache.put(e.request, copy));
        return response;
      });
    })
  );
});
