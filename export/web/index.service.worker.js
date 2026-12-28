// Self-destructing Service Worker to cleanly replace and remove Godot's old
// cache-first index.service.worker.js so iPhone Home Screen users immediately
// receive fresh builds without stale cached .pck files.
self.addEventListener('install', function () {
	self.skipWaiting();
});

self.addEventListener('activate', function (event) {
	event.waitUntil(
		caches.keys().then(function (keys) {
			return Promise.all(keys.map(function (k) { return caches.delete(k); }));
		}).then(function () {
			return self.registration.unregister();
		}).then(function () {
			return self.clients.matchAll({ type: 'window' });
		}).then(function (clients) {
			clients.forEach(function (client) {
				if (client && 'navigate' in client) {
					client.navigate(client.url);
				}
			});
		})
	);
});
