# Cross-Platform Mobile: React Native, Flutter, and Wrapping the Web App (Capacitor)

When one codebase ships to iOS and Android — and specifically for wrapping the existing React + Vite apps (portfolio, Takeoff Engine, TesselMap) with Capacitor.

**Enforcement:** `review` / `test` / `ci` (+ `manual` store steps).

## Choosing the approach

| Approach | When it fits | Trade-offs |
| --- | --- | --- |
| **Capacitor wrapper** around the existing React/Vite app | You already have a responsive web app and want an App Store/Play presence, push, camera, offline shell, native plugins | App is a WebView: UI performance/feel is web; must still meet Apple's "minimum functionality" guideline (not just a repackaged website); native features through plugins; web app must be mobile-ready (`web/README.md`) |
| **React Native (Expo)** | You want a real native UI and device APIs, sharing TS skills/React patterns | Separate UI codebase from the web app; Expo managed workflow simplifies builds (EAS) but adds tooling/vendor; native modules for missing features |
| **Flutter** | You want pixel-consistent custom UI across platforms and a single Dart codebase | New language/toolchain; web/desktop third; larger binary; not aligned with the TS/React stack used elsewhere |
| **Native (Swift/SwiftUI + Kotlin/Compose)** | Deep hardware/OS integration, best performance/feel, widgets/extensions | Two codebases; highest cost — see [`ios.md`](ios.md) and [`android.md`](android.md) |
| **PWA only** | Content/portfolio, light utility, no store needs | No store distribution; iOS PWA limitations (push less reliable, storage eviction, no background sync) |

**Default for this account:** website = responsive web/PWA; if Takeoff Engine/TesselMap go mobile, start with a well-built responsive PWA + Capacitor wrapper if store distribution or native capabilities (camera capture, push, offline capture) are actually required; go React Native/Expo or native only if the product's core UX is mobile-first.

## Capacitor wrapper (React + Vite app) rules

- Keep **one UI codebase**: the web app. Capacitor only adds a native shell + plugins. Don't fork the UI into a second codebase; branch behaviour with a platform check (`Capacitor.isNativePlatform()`), not a copy.
- Project setup: `npx cap add ios` / `android`; `webDir` points to `dist`/`build`; `npx cap sync` after every web build; commit the `ios/`/`android/` project folders (they're source) but ignore generated build artifacts; CI builds web → sync → platform build.
- **Mobile-first web baseline** is mandatory before wrapping: 100dvh, safe-area insets (`env(safe-area-inset-*)`, `viewport-fit=cover`), 16px inputs no-zoom, no hover-only controls, 44/48px touch targets, no horizontal scroll at 320px, dark mode, reduced motion (`web/README.md` §4, `design/avoiding-ai-ui-slop.md` mobile section).
- **Plugins:** prefer official `@capacitor/*` plugins; vet third-party plugins (maintenance, permissions, privacy manifests for iOS, Play Data Safety for Android) before adding; pin versions; plugin permissions must match the feature (camera only if you capture).
- **Native-feeling basics:** splash screen + app icon (all sizes, light/dark/tinted for iOS 18+), status bar style per theme, back button handling on Android (`@capacitor/app` backButton → router history, exit only at root), keyboard resize behaviour (`resize: 'body'`/`ionic` modes; avoid content hidden behind keyboard), pull-to-refresh disabled or implemented intentionally, external links open in system browser (in-app browser for OAuth), no white flash on launch (match theme background).
- **Routing:** deep links/App Links/Universal Links map to app routes (`?lang=` preserved); OAuth redirects return to the app via custom scheme/universal link allow-listed in `Info.plist`/`AndroidManifest`; validate `next` paths (`web/README.md` §5).
- **Offline & updates:** service worker/PWA caching rules (`web/README.md` §8) plus native shell: show cached content when offline; pull-to-refresh triggers data refresh; handle app resume (`@capacitor/app` `appStateChange`) by refreshing stale data.
- **OTA updates:** Apple guideline 3.1.2/2.5.2 allows JS/asset updates that don't change the app's primary purpose (Capacitor `@capgo/capacitor-updater`/Ionic Appflow style) — but any *new feature* or native permission change requires a store release; keep a kill switch to disable a bad OTA bundle and fall back to bundled assets; never ship a web deploy that breaks the native shell without testing in the wrapper.
- **Push:** `@capacitor/push-notifications` → APNs/FCM as in ios.md/android.md; request permission at value moment; token → backend keyed by user/device.
- **Payments (digital goods):** store rules apply to the wrapper too — subscriptions for digital content must use StoreKit/Play Billing (capabilities or RevenueCat-style SDK) and be verified server-side; external web checkout is not allowed for digital subscriptions except permitted exceptions. Physical services may use external payment.
- **Store review for wrappers:** Apple rejects apps that are just a website ("minimum functionality" 4.2) — ensure native value (push, offline, camera, share, account) and no broken web-only interactions; provide demo login for review; declare WebView/cookie usage in privacy answers.
- **Performance:** keep the JS bundle within budget (`frontend/performance.md`), lazy-load routes, avoid heavy WebGL/3D on low-end devices, test on a real mid-range Android + current iPhone; measure startup and scroll; avoid layout jank from late images (reserve dimensions).
- **Native project hygiene:** iOS/Android project files are source — version-control them; signing via CI secrets (App Store Connect API key, Android keystore); build numbers/versions bumped by CI; don't hand-edit generated platform files without documenting why (capacitor config in `capacitor.config.ts` is the source of truth).

## React Native / Expo rules

- TypeScript strict; **Expo** (managed + dev builds) unless a native module forces bare workflow; EAS Build/Submit for CI; project structure mirrors the web app (`src/features/...`, `src/components/...`, `src/lib/`).
- Navigation: Expo Router (file-based) or React Navigation; typed routes; deep links via universal/app links; preserve web routes/params where shared logic.
- UI: React Native primitives (View/Text/FlatList/SectionList/Pressable) — not HTML/WebView; `SafeAreaView`/`useSafeAreaInsets`; `useWindowDimensions` for adaptive layouts; `FlatList`/`FlashList` with `keyExtractor`, `getItemLayout`, memoized rows for long lists; avoid inline styles churn.
- Styling: design tokens shared from the web design system (colours/typography/spacing) mirrored in a theme module; dark mode via `useColorScheme`; no hardcoded hex; fonts loaded via Expo Font config.
- State/data: React Query/TanStack Query + Zustand/Redux as the repo chooses; SecureStore/Keychain for tokens; AsyncStorage only for non-sensitive; SQLite/WatermelonDB for offline; background sync via `expo-background-task`/`expo-task-manager` (idempotent, no guaranteed schedule).
- Permissions: `expo-camera`/`expo-image-picker` etc. request at use with rationale; `Info.plist` strings via `app.json` config plugin; Android permissions declared in config plugins; handle denial gracefully.
- Push: `expo-notifications` + APNs/FCM credentials in EAS; same push rules as native (`ios.md`, `android.md`).
- Testing: Jest + React Native Testing Library for components/hooks; Maestro/Detox E2E for critical journeys; snapshot tests; CI via EAS Build on PR for preview + tests.
- Performance: Hermes engine (default), avoid bridge churn, `React.memo`/`useCallback` where measured, images via `expo-image` with caching, startup profiling; release builds test (not dev mode).
- Versioning: `version` (store) + `ios.buildNumber`/`android.versionCode` auto-increment in EAS; `app.json` config per profile (development/preview/production) — no dev API URLs in prod profile.

## Flutter notes (if used)

- Null-safety, `flutter_riverpod`/`bloc` as chosen; feature-first folders; `go_router` with typed routes and deep links; Material 3 + Cupertino where appropriate; `Semantics` widgets for accessibility; `MediaQuery` textScaler (up to 2.0) and `SafeArea`; `flutter_secure_storage` for tokens; `dio`/`http` with timeouts; `in_app_purchase` with server verification; FCM via `firebase_messaging`; flavors per environment; `flutter test` + `integration_test` + golden tests; version/build in `pubspec.yaml` bumped per release; CI with `flutter build ipa`/`appbundle` and fastlane/Codemagic.

## Shared cross-platform checklist

- [ ] Approach justified (Capacitor wrapper vs RN/Expo vs Flutter vs native); no duplicate UI codebase.
- [ ] Web baseline mobile-ready (safe areas, 100dvh, 16px inputs, touch targets, no hover-only, dark mode, reduced motion) before wrapping.
- [ ] Native shell essentials: icons/splash (light/dark), status bar, Android back handling, keyboard insets, external links in system browser, deep links/App Links + OAuth return validated.
- [ ] Plugins vetted and permission-matched; privacy manifest (iOS) / Data Safety (Android) updated for every plugin/SDK.
- [ ] Secure storage (Keychain/Keystore/SecureStore), ATS on / no cleartext, WebView restricted, no secrets in bundle.
- [ ] Store billing for digital goods (StoreKit/Play Billing) verified server-side, restore purchases, disclosures + manage link; OTA updates feature-neutral with kill switch.
- [ ] Push via APNs/FCM with permission at value moment, token lifecycle, no PII in payloads; background work idempotent.
- [ ] App Store minimum-functionality satisfied (native value, demo account for review); Play data safety + account deletion.
- [ ] Version/build numbers auto-incremented in CI; signed builds via CI secrets; TestFlight/Play internal before production; crash-free rate + staged rollout monitored.
- [ ] Tests: unit + component + E2E (Maestro/Detox/XCUITest/Espresso) + screenshots; accessibility (VoiceOver/TalkBack, font scale, contrast, reduced motion); device matrix includes small screen + older OS.
