# iOS App Standards (Swift / SwiftUI)

For native iOS (and iPadOS / Mac Catalyst if the project targets them). Cross-platform wrappers: see [`cross-platform.md`](cross-platform.md).

**Enforcement:** `review` / `test` / `ci` (+ `manual` App Store review steps).

## Project setup and tooling

- **Swift 5.9+/6** with strict concurrency where the project enables it; deployment target is a deliberate choice (don't silently raise it — it drops users; don't lower it below what APIs/SDKs require).
- **SwiftUI first** for new UI; UIKit only for things SwiftUI can't do well (complex `UICollectionView` layouts, some camera/AVFoundation previews, custom text input). Don't mix paradigms in one screen without a reason.
- Project structure by feature: `App/` (entry, dependency container), `Features/<Name>/` (View + ViewModel + models), `Core/` (networking, auth, storage, design system), `Resources/` (Assets.xcassets, fonts, localizations). No giant `ContentView.swift`.
- **SPM (Swift Package Manager)** for dependencies; avoid CocoaPods/Carthage in new projects. Pin exact versions/resolved file committed; justify each dependency (`security/supply-chain.md`).
- Configuration: `xcconfig` files per environment (Debug/Staging/Release), scheme-based env selection; `Info.plist` values for API base URLs, never production URLs hardcoded in release-only code. Secrets are never in the app binary — server-issued tokens only; public SDK keys (e.g. Maps, Firebase plist) are acceptable only if designed as public keys with restrictions.
- Bundle id naming consistent (`com.pattyg.<app>`); entitlements/capabilities minimal (push, associated domains, keychain sharing only when used).
- Git: `.gitignore` for `xcuserdata/`, `DerivedData/`, `.build/`, credentials; never commit provisioning profiles with private keys or `.p12`/`.mobileprovision` secrets.

## Swift/SwiftUI conventions

- **State management:** `@Observable` (Observation) or `ObservableObject` + `@StateObject`/`@EnvironmentObject`; views are value types, view models `@MainActor`; no business logic in `body`, no network calls in `body` or `init` of a view (use `.task`).
- **Concurrency:** `async`/`await` + structured concurrency (`TaskGroup`); `@MainActor` for UI-touching state; cancel tasks on view disappear (`.task` does this automatically); no `DispatchQueue.main.asyncAfter` for sequencing; never block the main thread (network/JSON/database off-main). Sendable types across actors.
- **Codable models** matching the API contract (`api/versioning.md`); date decoding strategy explicit (ISO 8601 with/without fractional seconds — test both); avoid force-unwrapping decoded fields (`try?` + validation/error state).
- **Navigation:** `NavigationStack` with typed paths/routes; deep links map to route values; preserve state on iPad multi-column (`NavigationSplitView`); sheets/full-screen covers dismissible with `@Environment(\.dismiss)`; no custom back buttons that break swipe-back unless required.
- **Design system:** colour/typography/spacing as asset-catalog colours + `Font` extension tokens, both light/dark (and high-contrast) variants; SF Symbols for icons; no hardcoded hex in views (`design/tokens.md`); brand accent used sparingly.
- **Strings:** `LocalizedStringKey`/`String(localized:)` with keys in `Localizable.xcstrings` (or `en.lproj`), no hardcoded user-facing English in views (`i18n/` adapted); plurals via string catalogs; dates/numbers with `FormatStyle` using locale.
- **Errors and states:** every screen handles loading, empty, error (message + retry), and offline; no silent `try?` swallowing; present errors in context (inline banners/alerts), log details without PII (`observability/README.md`).
- No force-unwraps (`!`) except genuinely impossible-to-fail invariants with a comment; no `fatalError` on user input; no `try!`.
- Memory/retain cycles: `[weak self]` in escaping closures; cancel Combine subscriptions/tasks on deinit; avoid heavy `@Published` churn.

## Human Interface Guidelines

- Native navigation bars, tab bars (≤ 5 tabs), toolbars, context menus, swipe actions, pull-to-refresh, native sheets with detents; use `.searchable` for search; avoid custom hamburger menus.
- Respect **safe areas** and the home indicator; **Dynamic Island/notch** layouts; avoid content under the status bar; adapt to iPad size classes, Split View/Slide Over, Stage Manager.
- **Dark mode** from day one (semantic colours: `.label`, `.secondaryLabel`, `.systemBackground`, `.separator`); test both appearances; no pure-white-on-black harshness or low-contrast greys.
- Support **Dynamic Type** (`.font(.body)` text styles, never fixed heights on text rows; `ViewThatFits`/scrollable layouts for accessibility sizes); support **Bold Text**, **Increase Contrast**, **Reduce Motion** (check `accessibilityReduceMotion`), **Reduce Transparency**, **Differentiate Without Colour**.
- Haptics sparingly (`UIImpactFeedbackGenerator`/`.sensoryFeedback` on meaningful actions); no gratuitous animation; motion ≤ 300ms.
- Widgets/Live Activities/App Intents only if they add value — they're separate extensions with their own targets, provisioning, and testing.

## Accessibility (iOS)

- Every interactive control has an accessible label/hint via `.accessibilityLabel`/`.accessibilityHint`; icon-only buttons need `.accessibilityLabel`; decorative images `.accessibilityHidden(true)`.
- Images have meaningful `Image` labels `.accessibilityLabel` or `alt`-equivalent; custom views expose traits (`.isButton`, `.isHeader`, adjusted order `.accessibilitySortPriority`); grouping sensible (don't read a button's icon+label as two elements).
- VoiceOver traversal order matches visual order; modal/sheet focus managed; announcements (`.accessibilityAnnouncement`/`AccessibilityNotification`) for async result updates.
- Min tap target 44×44pt; custom controls keyboard-navigable on iPad/Mac (hardware keyboard focus) and support Voice Control names.
- Test with Accessibility Inspector + VoiceOver on device at large Dynamic Type; run XCUITest with accessibility identifiers.
- Reduce Motion honoured (`@Environment(\.accessibilityReduceMotion)`); don't disable system gestures (swipe-back).

## Security and storage

- **Keychain** (`kSecClassGenericPassword`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` for tokens) — never `UserDefaults` for tokens/PII; Keychain access group only if an extension needs it.
- Files with sensitive data use `Data Protection` class (`.completeFileProtection`); exclude caches from backup via `URLResourceValues.isExcludedFromBackup`; purge sensitive caches on logout/background.
- **Biometrics:** `LocalAuthentication` (Face ID/Touch ID) gating sensitive views; fallback to device passcode (`deviceOwnerAuthentication`); never roll custom biometric checks; lock when app backgrounds (`scenePhase`) if the product requires.
- Network: **ATS on** (no `NSAllowsArbitraryLoads`); use `URLSession`/`URLSessionConfiguration.ephemeral` as appropriate; no cleartext; certificate pinning only with a rotation plan; validate server responses (status, schema, content-type).
- WebView (`WKWebView`): load only allow-listed origins, no `allowUniversalAccessFromFileURLs`, validate JS ↔ native bridge messages, don't expose tokens to JS unless using a trusted first-party page.
- Deep links / Universal Links: validate path parameters, require auth on protected routes (check server), don't take tokens from query params in a way that can leak (Referrer/logs).
- Dependencies: SPM resolved file committed, review new packages; prefer Apple frameworks; check for privacy-manifest entries (`PrivacyInfo.xcprivacy`) each dependency requires/declares.

## Privacy manifests and App Store Connect

- `PrivacyInfo.xcprivacy`: declare collected data types + purposes, tracking domains, with accurate "Required Reason API" reasons (UserDefaults, file timestamps, system boot time, disk space — mandatory since 2024). Every SDK should have its own manifest; your app manifest aggregates.
- App Store Connect **App Privacy** answers must match the manifest and actual practice (identifiers, usage data, purchases, contacts, etc.); update on every SDK/feature addition.
- **ATT:** `NSUserTrackingUsageDescription` and `AppTrackingTransparency.requestTrackingAuthorization` before accessing IDFA/cross-app tracking; app must work without permission.
- `Info.plist` usage strings are specific and honest: e.g. `NSCameraUsageDescription` "Scan takeoff sheets and attach photos to projects" — not "App needs camera".
- Support URL, privacy policy URL, marketing URL live and reachable (`legal/README.md`); age rating questionnaire; export compliance (only encryption that's exempt, or annual self-classification); comply with account-deletion requirement (in-app deletion flow) if account creation exists.

## In-app purchases and subscriptions (StoreKit 2)

- Use **StoreKit 2** (`Product`, `Transaction`, `Transaction.updates`, `AppStore.sync()`); products defined in App Store Connect with matching ids in code; fetch locally for display, never hardcode prices.
- Flow: display localized price/period → purchase → get signed JWS transaction → send to backend → backend verifies via App Store Server API (and App Store Server Notifications V2 webhooks) → grants/updates entitlement idempotently → client observes `Transaction.updates` and refreshes entitlement from server (`payments/README.md`, `security/double-execution.md`).
- **Restore purchases** button present; handle `verified` vs `unverified`, revoked/refunded, `upgraded`/`downgraded` states, Ask to Buy deferred, interrupted purchases (`purchase(id:)` with progress/`SKStorefront`), and `AppStore.sync()` on launch for interrupted transactions.
- Subscription offer screens show price, period, trial, what unlocks, and link to Manage Subscription (`showManageSubscriptions(in:)`); restore/terms/privacy links per App Review Guidelines 3.1.2; no dark patterns.
- Test with StoreKit configuration file (local) + TestFlight sandbox accounts; test renewal, cancellation, billing retry, upgrade mid-cycle.
- Purchases of physical services / real-world work are *not* IAP (use external payment per guidelines) — decide by content type.

## Push notifications (APNs)

- Request authorization at a point where the user understands the value, not at cold launch; handle denied gracefully (in-app inbox for important state).
- Register with APNs via `UNUserNotificationCenter`, upload device tokens to backend keyed by user+device; invalidate tokens on logout; backend uses token-based auth (`.p8` key) and idempotent sends.
- Implement `UNNotificationServiceExtension` for rich media/badges if needed; category actions for quick replies; deep link from notification payload validated like any deep link.
- Don't send secrets/PII in push payloads (displayed on lock screen); payload size ≤ 4 KB; use silent pushes sparingly (throttled by iOS).
- Test on real device (simulators don't get APNs except via simulated payloads).

## Background work and lifecycle

- Use SwiftUI `scenePhase` to save state, lock sensitive UI, pause timers; persist state for process death.
- Background tasks: `BGAppRefreshTask`/`BGProcessingTask` for deferred work (must be fast, idempotent, no guaranteed schedule); URLSession background configuration for uploads/downloads; `BGTaskScheduler` registered identifiers in Info.plist.
- Never rely on background execution for user-visible critical flows; show progress and allow foreground completion.
- Location/health/camera usage stops when not needed; energy: batch network, avoid polling timers, use push instead of polling.

## Testing and CI

- **XCTest** for unit tests (view models, formatting, decoding — date formats, error mapping, entitlement logic); Swift Testing (`@Test`) where the project uses it.
- **XCUITest** for critical journeys: onboarding, sign-in, main flow, purchase (StoreKit test config), deep link, settings toggle, permission-denied path, empty/error state; use accessibility identifiers, not label text.
- Snapshot tests (swift-snapshot-testing) for key screens light/dark/large text; assert on pixel diffs in CI with pinned simulator.
- **Xcode Cloud / GitHub Actions macOS runner** (or fastlane) in CI: build, test on simulator, lint (SwiftLint/SwiftFormat if configured), bump build number (`agvtool`/`fastlane`, unique per upload), archive + upload to TestFlight on tag (`xcrun altool`/`notarytool` not needed for iOS; use `xcrun altool`/Xcode Cloud). Secrets as CI secrets (App Store Connect API key `.p8` — store as base64 secret, not repo).
- Version: `MARKETING_VERSION` (semver) + `CURRENT_PROJECT_VERSION` (build number) auto-bumped; release notes from changelog; TestFlight internal testers before App Review submission; staged phased release for App Store updates.
- PR checklist: tests pass, no warnings in added code, SwiftLint clean, privacy manifest unchanged or updated with justification, Info.plist strings reviewed for new permissions.

## App Store review pitfalls

- Missing privacy manifest / inaccurate App Privacy answers (rejection).
- Account deletion flow absent for account-creating apps.
- Sign in with Apple required if other third-party social logins are offered (Guideline 4.8); full login/signup checklist: [`../security/login-and-signup.md`](../security/login-and-signup.md).
- Using external payment links/web checkout for digital subscriptions (3.1.1) except allowed exceptions.
- Vague usage strings, requesting permissions not tied to visible features.
- Placeholder content/fake features/demo-login required ("Sign-in required" without demo account in review notes → provide a test account).
- Bugs at launch (crash on iPad, on Dark Mode, on iOS current major) — test on current shipping iOS + one older.
- Background location without justification; silent audio; battery-draining polling.
- Screenshots/metadata mismatching the app ("hidden" features not visible to review).
- Missing ATT prompt before tracking; using IDFA without permission.

## iOS checklist

- [ ] SwiftUI-first, feature-foldered project; SPM pinned; no secrets in binary; env config via xcconfig.
- [ ] View models `@MainActor`, async/await, tasks cancelled, no main-thread blocking, no force-unwraps.
- [ ] HIG-native navigation/tabs/sheets, safe areas, iPad size classes, dark mode, Dynamic Type, Reduce Motion, haptics restrained.
- [ ] VoiceOver labels/hints/traits/order, 44pt targets, Accessibility Inspector + XCUITest identifiers.
- [ ] Keychain for tokens, Data Protection, biometric gate, ATS on, WKWebView restricted, deep links validated.
- [ ] PrivacyInfo.xcprivacy accurate (data types, tracking domains, required-reason APIs), ATT before tracking, usage strings specific, in-app account deletion.
- [ ] StoreKit 2 purchase → server verification (Server API + V2 notifications) → idempotent entitlement; restore purchases; subscription screen disclosures + manage link; StoreKit local tests.
- [ ] Push: permission at value moment, device token to backend, logout invalidates, no PII in payloads, real-device test.
- [ ] Background: scenePhase persistence, BGTask fast/idempotent, no polling.
- [ ] XCTest + XCUITest + snapshot tests in CI; build number auto-bumped; TestFlight internal then App Review; phased release.
