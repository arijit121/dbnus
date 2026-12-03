# Web Fast-Loading Rules

Guidelines to preserve and enforce fast initial load, bundle splitting, caching, and non-blocking startup for Flutter Web in `FrontEnd`.

---

## 1. HTML Shell & Critical Resource Loading (`web/index.html`)

- **Preconnect only critical origins**: Keep `<link rel="preconnect" ... crossorigin>` for `fonts.googleapis.com`, `fonts.gstatic.com`, and `www.gstatic.com`. Avoid adding unused third-party preconnects.
- **Preload boot-critical assets**: Keep `<link rel="preload">` for:
  - `style/styles.css` (`as="style"`)
  - `design/dashboard-loader.html` (`as="fetch" crossorigin`)
  - `flutter_bootstrap.js` (`as="script"`)
  - `js/route_listener.js` (`as="script"`)
  - `js/dynamic_js_loader.js` (`as="script"`)
- **Non-blocking CSS**: Load `style/styles.css` asynchronously with `media="print" onload="this.onload=null;this.removeAttribute('media');"`.
- **Inline early PWA listeners**: Keep `beforeinstallprompt` (`window.__pwa_deferred_prompt`) and `appinstalled` handlers inlined in `<head>` instead of referencing an external render-blocking script.
- **Immediate first-paint shell**: Keep `#web-loader` (`position: fixed; inset: 0; background: #f8fafc; z-index: 9999;`) directly in `<body>` so users see content before Flutter boots.
- **Defer/async scripts**: Load `js/route_listener.js` and `js/dynamic_js_loader.js` with `defer`, and `flutter_bootstrap.js` with `async`. Register `firebase-messaging-sw.js` only after `window` `load`.

---

## 2. Flutter Bootstrap & Loader Handoff (`web/flutter_bootstrap.js`)

- **Explicit loader configuration**: Keep `entrypointBaseUrl`, `assetBase`, `canvasKitBaseUrl`, optional `?renderer=` override, `serviceWorkerSettings`, and `wasmAllowList` (`blink`, `webkit`, `gecko`) configured in `_flutter.loader.load`.
- **Signal readiness immediately**: Inside `onEntrypointLoaded`, run `initializeEngine({assetBase})` and `appRunner.runApp()`, then immediately set `window.flutterAssetBase = assetBase` and `window.flutterLoaded = true`.
- **Do not block SEO cleanup**: Clean up `#web-seo-content-loader` immediately without awaiting `addDelay(...)`.
- **Fade out `#web-loader` smoothly**: Use `getConnectionDelay()` (`MIN_DELAY = 1000`, `MAX_DELAY = 10000`, error fallback `400ms`) only for the `#web-loader` opacity transition (`pointerEvents = "none"` → `opacity = "0"` → `web_loader.remove()`).

---

## 3. Route-Aware Skeletons & On-Demand JS (`web/js/`)

- **Gate HTML loaders on boot state (`web/js/route_listener.js`)**: Check `window.flutterLoaded === true` before fetching/rendering `#web-loader` skeletons (`design/dashboard-loader.html`, `design/bio-data-loader.html`, `design/dynamic-loader.html`). Once Flutter is running, do not fetch loader HTML on route changes.
- **Lazy-load feature scripts (`web/js/dynamic_js_loader.js`)**: Load optional or feature-specific JavaScript on demand via `dynamicJsLoader` (`JsProvider.loadJs`) instead of adding `<script>` tags to `web/index.html` or preloading unused libraries (e.g., jQuery) at startup.

---

## 4. Hosting, Caching & Cross-Origin Isolation (`firebase.json`)

- **Cross-origin isolation**: Keep `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp` on `**` to enable `crossOriginIsolated` / `SharedArrayBuffer` for multi-threaded Wasm execution.
- **Explicit Wasm/ESM MIME types**: Keep `Content-Type: application/javascript` for `**/*.mjs` and `Content-Type: application/wasm` for `**/*.wasm`.
- **Immutable static caching**: Keep `Cache-Control: public, max-age=31536000, immutable` on `**/*.@(js|mjs|wasm|css|png|jpg|jpeg|gif|svg|webp|woff|woff2|ttf|ico)`.
- **Fresh entrypoints**: Keep `Cache-Control: no-cache, no-store, must-revalidate` on `index.html` and `flutter_service_worker.js` so new deployments take effect immediately.

---

## 5. Dart Code Splitting & Deferred Loading Boundaries (`lib/`)

- **Platform entrypoint split (`lib/main.dart`)**: Conditionally import `main_web.dart` (`if (dart.library.js_interop)`) vs `main_app.dart` (`if (dart.library.io)`) with `deferred as main_runner` so web builds do not eagerly bundle native entrypoint code.
- **Non-blocking web startup (`lib/main_web.dart`)**:
  - Trigger `url_strategy.loadLibrary()` without blocking `runApp`.
  - Defer non-critical startup work (`FirebaseService.setAnalyticsCollectionEnabled()`, `FirebaseService.generateToken()`, `JsProvider.loadJs(jsPath: "assets/js/storage-utils.js")`) inside `WidgetsBinding.instance.addPostFrameCallback`.
- **Defer feature pages and heavy optional modules**:
  - Import feature route pages in `lib/navigation/router_manager.dart` and `lib/navigation/custom_router/custom_route.dart` using `deferred as <alias>`.
  - Wrap deferred GoRouter pages in `DeferredLoaderWidget` (`lib/shared/ui/organisms/deferred_loader/deferred_loader_widget.dart`) so a shimmer placeholder (`CustomSimmerWidget`) renders while the chunk downloads and errors are caught cleanly.
  - Keep heavy optional plugins/widgets (`printing`, `file_picker`, `pdf_viewer_widget`, `youtube_inappwebview_player`, `speech_to_text`, heavy feature dialogs/sheets) `deferred as` and call `loadLibrary()` only when triggered.
- **Do NOT over-defer lightweight core utilities or the shell**:
  - Keep core utilities and the navigation shell (`LandingUi`, `ValueHandler`, `JsProvider`, `Firebase`, `CrashUtils`, `LocalizationUtils`, `LocalPreferences`, `ConnectionUtils`) as direct imports.
  - Keep `GoRouter.redirect` synchronous—never block route transitions by awaiting deferred utility imports on every navigation event.
