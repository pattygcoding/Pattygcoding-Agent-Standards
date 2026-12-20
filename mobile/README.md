# Mobile App Standards

Rules for mobile apps — **iOS first** (Swift/SwiftUI, plus iPad and Mac Catalyst if applicable) and **Android** (Kotlin/Jetpack Compose), with notes for cross-platform (React Native/Flutter) and wrapping the web app (Capacitor/PWA).

| Guide | Covers |
| --- | --- |
| [`ios.md`](ios.md) | Swift/SwiftUI conventions, HIG, accessibility (VoiceOver, Dynamic Type), Keychain, networking/ATS, StoreKit/IAP, APNs, privacy manifest, App Store review, XCTest, build numbers, TestFlight |
| [`android.md`](android.md) | Kotlin/Compose, Gradle version catalogs, Material 3, TalkBack/font scale, Keystore, network security config, Play Billing, FCM, Play data safety, Espresso, Play tracks |
| [`cross-platform.md`](cross-platform.md) | React Native/Flutter notes, Capacitor wrapper for the React web app, plugin vetting, OTA update rules, Detox/Maestro |

**Enforcement:** `review` / `test` / `ci` (plus `manual` for store submission).

## Principles that apply to every platform

1. **Follow the platform's own design language.** iOS = Human Interface Guidelines (SF Symbols, SF Pro, native navigation/tab bars, swipe-back, safe areas, Dynamic Type, iOS dialogs/sheets). Android = Material 3 (Material icons, dynamic colour, predictive back, edge-to-edge). Don't make iOS look like Android or vice versa; brand belongs in content, colour, and typography accents — not in reimplementing the OS's chrome.
2. **Design for the platform's input modes:** thumb reach, one-handed use, touch targets ≥ 44×44pt (iOS) / 48×48dp (Android), gesture alternatives, and accessibility settings (large text, bold text, reduce motion, high contrast, dark mode).
3. **Offline-first and lifecycle-aware.** Mobile networks flake and the OS kills apps. Persist local state, show cached data while refreshing, handle background/foreground transitions, survive process death, and never block the main thread on network/disk/JSON parsing.
4. **Permissions just-in-time with explanation.** Ask only when the feature needs it, with a clear pre-permission rationale (usage strings must be specific — Apple rejects vague ones), degrade gracefully if denied, and never nag repeatedly.
5. **Security is stricter on mobile.** Tokens/credentials in Keychain/Keystore (never `UserDefaults`/plain `SharedPreferences`), TLS enforced (ATS on iOS, network security config on Android, no cleartext), no secrets in the binary, biometric gate where appropriate, jailbreak/root checks only as risk signal not control.
6. **Server is the source of truth for money and entitlements.** In-app purchases/subscriptions validated server-side (App Store Server API / Play Developer API webhooks) with idempotency; restore purchases supported; one subscription per account enforced server-side (`payments/README.md`).
7. **Privacy by design:** privacy manifest/nutrition labels (`PrivacyInfo.xcprivacy`, App Store Connect privacy answers, Play Data Safety form) must match what the app actually collects — update when adding SDKs/analytics; ATT (App Tracking Transparency) prompt before cross-app tracking; consent gating (`privacy/README.md`).
8. **Versioning:** iOS `CFBundleShortVersionString` = marketing `MAJOR.MINOR.PATCH`, `CFBundleVersion` = monotonically increasing build number (CI-generated). Android `versionName` + `versionCode` (increment every upload). Never reuse a build number/versionCode.
9. **Release discipline:** signed builds via CI (fastlane/App Center/Xcode Cloud/Gradle Play publishing), TestFlight/internal track before production, staged rollout, crash-free rate monitored, rollback = halt rollout (stores don't let you un-ship).
10. **Test on real devices** for the features that matter (camera, Keychain/biometrics, push, IAP, deep links) — simulators are not enough for those. Automated: unit + UI tests + snapshot/screenshot tests in CI.

## App vs mobile web — decide first

- **Marketing site / portfolio:** responsive web only; don't build a native app to show a portfolio (`frontend/`, `design/`, `accessibility/`). A PWA/Add-to-Home-Screen is enough.
- **Takeoff Engine / TesselMap:** web-first SPAs (React + Vite), works on mobile browsers (`web/README.md` mobile viewport rules). Go native/cross-platform only if there is a concrete need (offline field use, camera/AR, push, store distribution). If wrapping with Capacitor, follow `cross-platform.md` and keep the web app as the single UI codebase.
- **Native app features worth a real app:** camera/AR/measurement, background location, push engagement, offline data capture, hardware sensors, App Store presence.

## Shared platform checklists

### Privacy & permissions (both platforms)

- [ ] Every permission has a specific usage description in plain language (Info.plist `NS*UsageDescription`; Android manifest + rationale dialog for dangerous permissions).
- [ ] No background location/microphone/camera unless the feature is core and explained at review; no "always allow" asks without a reason.
- [ ] Privacy manifest (iOS `PrivacyInfo.xcprivacy`, required reasons for APIs, tracking domains) + App Store privacy answers + Play Data Safety form match actual SDK collection; updated when adding analytics/crash/ads SDKs.
- [ ] ATT prompt (iOS) before any cross-app tracking/IDFA access; consent recorded; no fingerprinting workaround.
- [ ] Data deletion/export path available (in-app account deletion is required by App Store for apps with signup; privacy/README DSAR hooks).
- [ ] Crash/analytics SDKs redact PII; logs no tokens/emails.

### Security (both platforms)

- [ ] Tokens/passwords in Keychain (iOS) / Keystore-backed EncryptedSharedPreferences/DataStore (Android); secrets not in code/config/plist/gradle.
- [ ] TLS enforced (ATS default on iOS; Android `networkSecurityConfig` no cleartext, `usesCleartextTraffic=false`); certificate pinning optional where threat model warrants (and have a rotation plan).
- [ ] Biometric/device-credential gate for sensitive views; lock on background; secure flag to block screenshots for sensitive screens where appropriate.
- [ ] No tokens/secret keys in URLs or logs; deep links validate parameters and don't grant auth without server check.
- [ ] WebView: only same-origin/allow-listed URLs, JS bridges validated, no arbitrary URL loading (iOS `WKSecurityOrigin`/Android `WebViewClient` origin checks).
- [ ] Server APIs used by mobile: per-device/session auth, token refresh/rotation, revoke on logout, rate limits, idempotency for payment/grant endpoints (`security/double-execution.md`).

### Payments (both platforms)

- [ ] Digital goods/subscriptions use StoreKit 2 (iOS) / Play Billing (Android) per store rules (no external payment links for digital content unless store policy allows and locale permits).
- [ ] Purchase flow: fetch products → purchase → send receipt/transaction to backend → server verifies with Apple/Google API → grants entitlement idempotently → client refreshes entitlement.
- [ ] Restore purchases implemented (iOS required), handles pending/cancelled/deferred (Ask to Buy) states, handles refunds/revocation webhooks.
- [ ] Subscription management links to the store's management screen; no dark-pattern retention; clear price/period/trial disclosure before purchase.
- [ ] Server-side reconciliation job for renewals/billing retries; entitlement checks on every gated request.

### Testing & CI (both platforms)

- [ ] Unit tests for view models/domain logic (no UI dependency); repository/network mocked.
- [ ] UI tests for critical journeys: onboarding, sign-in, core flow, purchase (store test env), deep link, settings toggle, permission denied path.
- [ ] Accessibility checks: VoiceOver/TalkBack traversal of main screens, Dynamic Type/large font rendering, contrast in light/dark, reduced motion.
- [ ] Screenshot/snapshot tests pinned to device/OS font scaling; run in CI.
- [ ] CI builds debug + release (unsigned/signed), runs unit/UI tests, bumps build number, uploads to TestFlight/Play internal track on tags; release notes generated from changelog (`release/README.md`).
- [ ] Device matrix: smallest supported screen, current OS, one older OS, dark mode, offline/airplane mode, low battery mode.

## Anti-patterns

- Copying a web layout 1:1 into a mobile app (tiny touch targets, hover states, no native navigation).
- Requesting all permissions at launch; vague usage strings ("needs camera").
- Storing auth tokens in `UserDefaults`/`SharedPreferences`; embedding API secret keys in the app.
- Client-side entitlement checks only; trusting a client "isPro" flag; not validating receipts server-side.
- Blocking the main thread on network/parsing; no offline/error states.
- Ignoring Dynamic Type/font scaling or landscape/small screens; fixed pixel layouts.
- Same build number uploaded twice; distributing ad-hoc/enterprise builds to public via test links.
- Adding an analytics/ads SDK without updating privacy manifests and consent.
- Deep links that bypass auth or accept arbitrary URLs.
- Hardcoded base URLs per environment left pointing at staging in release builds.
