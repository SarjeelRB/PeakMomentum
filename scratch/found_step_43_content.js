Created At: 2026-06-23T16:06:48Z
Completed At: 2026-06-23T16:06:48Z
File Path: `file:///c:/Users/SARJEEL/Desktop/PeakMomentum/sw.js`
Total Lines: 67
Total Bytes: 1653
Showing lines 1 to 67
The following code has been modified to include a line number before every line, in the format: <line_number>: <original_line>. Please note that any changes targeting the original code should remove the line number, colon, and leading space.
1: const CACHE = 'peakmomentum-v21';
2: const ASSETS = [
3:   '/',
4:   '/app.html',
5:   '/manifest.json',
6:   '/icon-192.png',
7:   '/icon-512.png',
8:   '/sw.js',
9:   '/css/styles.css',
10:   '/js/app.js',
11:   '/pages/habits.html',
12:   '/pages/performance.html',
13:   '/pages/focus.html',
14:   '/pages/coach.html',
15:   '/pages/journal.html',
16:   '/pages/breathing.html',
17:   '/pages/add.html',
18:   '/pages/achievements.html',
19:   '/pages/settings.html',
20:   '/pages/tracking.html'
21: ];
22: 
23: self.addEventListener('install', e => {
24:   e.waitUntil(
25:     caches.open(CACHE).then(c => c.addAll(ASSETS))
26:   );
27:   self.skipWaiting();
28: });
29: 
30: self.addEventListener('activate', e => {
31:   e.waitUntil(caches.keys().then(keys =>
32:     Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))
33:   ));
34:   self.clients.claim();
35: });
36: 
37: self.addEventListener('fetch', e => {
38:   if (e.request.method !== 'GET') return;
39: 
40:   if (e.request.mode === 'navigate') {
41:     e.respondWith(
42:       fetch(e.request)
43:         .then(response => {
44:           const copy = response.clone();
45:           caches.open(CACHE).then(cache => cache.put('/app.html', copy));
46:           return response;
47:         })
48:         .catch(() => caches.match(e.request).then(cached => cached || caches.match('/app.html')))
49:     );
50:     return;
51:   }
52: 
53:   e.respondWith(
54:     caches.match(e.request).then(cached => {
55:       if (cached) return cached;
56:       return fetch(e.request).then(response => {
57:         if (!response || response.status !== 200 || response.type !== 'basic') {
58:           return response;
59:         }
60:         const copy = response.clone();
61:         caches.open(CACHE).then(cache => cache.put(e.request, copy));
62:         return response;
63:       });
64:     })
65:   );
66: });
67: 
The above content shows the entire, complete file contents of the requested file.
