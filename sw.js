/* Vermillion Caramel Past Papers: lets the site open without internet after a first visit.
   Always tries the network first, so updates show straight away. Only this site's own files are kept;
   papers and sign-in always come from the internet. */
var CACHE = "vc-pages-v12";
var CORE = ["/", "/manifest.webmanifest", "/icon-192.png", "/favicon.ico", "/favicon-32x32.png",
  "/fraunces-600-700.woff2", "/inter-400-600.woff2"];
var NAV_TIMEOUT = 6000; /* on a very slow connection, show the saved copy after 6 s instead of waiting */

/* Save the core files one at a time, after the page has loaded (index.html registers this file on "load").
   A missing or failing file is just skipped: it never stops the install and never cancels the other downloads
   (cache.addAll gives up on all of them when one fails, which showed up as bursts of 499s in the Netlify log). */
self.addEventListener("install", function (e) {
  e.waitUntil(caches.open(CACHE).then(function (c) {
    return CORE.reduce(function (chain, url) {
      return chain.then(function () {
        return fetch(url).then(function (res) {
          if (res.ok && res.type === "basic") return c.put(url, res);
        }).catch(function () {});
      });
    }, Promise.resolve());
  }).catch(function () {}).then(function () { return self.skipWaiting(); }));
});
self.addEventListener("activate", function (e) {
  e.waitUntil(Promise.all([
    caches.keys().then(function (ks) {
      return Promise.all(ks.filter(function (k) { return k !== CACHE; }).map(function (k) { return caches.delete(k); }));
    }),
    self.registration.navigationPreload ? self.registration.navigationPreload.enable().catch(function () {}) : null
  ]).then(function () { return self.clients.claim(); }));
});

function save(key, res) {
  if (res && res.ok && res.type === "basic") {
    var copy = res.clone();
    return caches.open(CACHE).then(function (c) { return c.put(key, copy); }).catch(function () {});
  }
  return Promise.resolve();
}

self.addEventListener("fetch", function (e) {
  var r = e.request;
  if (r.method !== "GET") return;
  var u = new URL(r.url);
  if (u.origin !== self.location.origin) return;

  if (r.mode === "navigate") {
    /* Every page address (/?fbclid=..., /#physics) is the same one-page app: keep a single copy under "/". */
    var isApp = u.pathname === "/" || u.pathname === "/index.html";
    var net = Promise.resolve(e.preloadResponse).then(function (pre) { return pre || fetch(r); });
    if (isApp) e.waitUntil(net.then(function (res) { return save("/", res); }, function () {}));
    var fallback = function () { return caches.match("/"); };
    e.respondWith(new Promise(function (resolve) {
      var done = false;
      var timer = setTimeout(function () {
        fallback().then(function (m) { if (m && !done) { done = true; resolve(m); } });
      }, NAV_TIMEOUT);
      net.then(function (res) { if (!done) { done = true; clearTimeout(timer); resolve(res); } },
        function () { fallback().then(function (m) { if (!done) { done = true; clearTimeout(timer); resolve(m || Response.error()); } }); });
    }));
    return;
  }

  /* Other files from this site: network first, saved copy when offline. Ignore query strings for the key. */
  var key = u.origin + u.pathname;
  var net2 = fetch(r);
  e.waitUntil(net2.then(function (res) { return save(key, res); }, function () {}));
  e.respondWith(net2.catch(function () {
    return caches.match(key).then(function (m) { return m || Response.error(); });
  }));
});
