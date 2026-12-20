# Android App Standards (Kotlin / Jetpack Compose)

For native Android apps. iOS-first projects can ignore the platform specifics but the shared rules in [`README.md`](README.md) (privacy, payments, security, testing, versioning) apply to both.

**Enforcement:** `review` / `test` / `ci` (+ `manual` Play Console steps).

## Project setup and tooling

- **Kotlin** with **Jetpack Compose** + Material 3 for new UI; classic View/XML only for legacy screens (migrate feature by feature, don't rewrite for the sake of it).
- **Gradle Kotlin DSL + version catalog** (`gradle/libs.versions.toml`) for all versions; no hardcoded versions in module build files. Gradle wrapper committed and pinned; JDK toolchain pinned (`jvmToolchain(...)`).
- `minSdk`/`targetSdk` deliberate: `targetSdk` stays current (Play requirement); don't lower `minSdk` to chase users without checking library support; don't raise it silently.
- Modules by layer/feature when the app grows (`:app`, `:core:*`, `:feature:*`); for small apps, packages by feature (`feature/home`, `feature/settings`, `core/network`, `core/data`, `core/designsystem`). No god-module.
- Build types + flavors for `debug`/`release` (and `staging` if needed); env values via `BuildConfig`/`BuildKonfig` generated fields, never prod URLs hardcoded in release-only code paths; **secrets never in the APK/AAB** — only server-issued tokens/public SDK keys with key restrictions. Signing config from env/keystore properties not committed; keystore in CI secrets.
- ProGuard/R8 rules maintained per release; keep mapping files uploaded (Play Console deobfuscation) and test a release build, not just debug (R8 breaks reflection/serialization).
- `.gitignore`: `local.properties`, `*.keystore`, `*.jks`, `google-services.json` if not meant to be shared (or restrict keys), `build/`, `.idea/` except shared settings.
- Manifest: `android:allowBackup` decision (exclude sensitive), `usesCleartextTraffic="false"`, `networkSecurityConfig`, `exported` explicit on every component (Android 12+ requirement), minimal permissions, `enableOnBackInvokedCallback` for predictive back.

## Kotlin/Compose conventions

- **Architecture:** UI (Compose) → ViewModel (AndroidX `ViewModel`, `StateFlow<UiState>`) → Repository/UseCase → data sources (network DB/DataStore). Unidirectional data flow: state flows down, events flow up; no UI logic in composables beyond rendering and forwarding events.
- State: immutable data classes for `UiState` (Loading/Success/Error/sealed or data-class-with-flags), `collectAsStateWithLifecycle()` in composables; don't hold mutable state in singletons; survive config changes via ViewModel, process death via `SavedStateHandle`.
- Coroutines/Flow: `viewModelScope`, `repeatOnLifecycle`, suspend functions for IO, `Dispatchers.IO` for network/disk, `withContext` not `runBlocking`; structured concurrency (cancel scopes on clear); Flow `stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), initial)`; no global coroutine scopes leaking.
- Composables: small, stateless ones take data + callbacks, stateful wrappers hoist state; `remember` for expensive objects (`remember { … }`), `rememberSaveable` for UI state surviving process death; `LazyColumn` with stable keys (`items(list, key = { it.id })`); avoid heavy work in composition; use `derivedStateOf` for derived values.
- Navigation: Navigation Compose (or the project's type-safe Navigation 2.8+ routes) with serializable routes; deep links map to routes; preserve state on back stack; predictive back handled.
- Networking/JSON: Retrofit/OkHttp or Ktor client (pick one, used consistently) + `kotlinx.serialization` (or Moshi) with explicit date format handling; timeouts set; no cleartext; certificate pinning optional with rotation plan.
- Local storage: `DataStore` (preferences/proto) for settings; **Room** for structured offline data; **no sensitive tokens in SharedPreferences/DataStore plaintext** — use Keystore-backed encryption (e.g. `androidx.security.crypto` EncryptedSharedPreferences or Keystore-wrapped key + EncryptedFile/Room SQLCipher) or the Credential Manager/Block Store for passwords.
- Design system: `theme/` with Material 3 color scheme (light/dark, dynamic colour on Android 12+ optional), typography scale, shapes; tokens as `CompositionLocal`/MaterialTheme extensions — no hardcoded hex/sp (design/tokens.md). Icons from Material Symbols/`material-icons-extended` (avoid bloating: pick one set).
- Strings: `strings.xml` (plurals in `plurals`, formatted strings with placeholders, no concatenation), `Locale`-aware formatting via `NumberFormat`/`DateFormat`/`DateTimeFormatter` with `Locale.getDefault()`; RTL via start/end attributes; no hardcoded English.
- Error handling: no swallowed exceptions (`runCatching` only when handled); map HTTP/network errors to UI error states with retry; log with no PII (`observability/README.md`); crash reporting (Crashlytics/Sentry) configured per build type.

## Material 3 and Android UX

- Edge-to-edge by default (Android 15 enforces it): handle insets with `WindowInsets`/`Modifier.systemBarsPadding()`/`navigationBarsPadding()`; no content under system bars; predictive back animation respected (don't override system back for tab switching without `BackHandler` + confirmation pattern).
- Material 3 components: TopAppBar, NavigationBar (≤ 5 destinations)/NavigationRail on tablets, bottom sheets (`ModalBottomSheet` with `sheetState`), snackbars for transient feedback, dialogs sparingly; Material You dynamic colour where available (optional toggle).
- Adaptive layouts: `WindowSizeClass` for compact/medium/expanded; support tablets/foldables/landscape — `ListDetailPaneScaffold`/`NavigationSuiteScaffold` from material3-adaptive where the project includes it; don't lock orientation unnecessarily.
- Touch targets ≥ 48×48dp; spacing from the theme scale; no iOS-style swipe-back expectations; support gesture navigation insets.
- Motion: Material 3 transitions/motion scheme; respect **Remove animations** (`Settings.Global.ANIMATOR_DURATION_SCALE`/`LocalMotionDurationScale` — Material handles most; check custom animations); keep durations short.
- Dark theme/surface hierarchy via `MaterialTheme.colorScheme`; pure black optional (`dynamicDarkColorScheme` vs dark scheme); test both.
- Haptics via `HapticFeedback`/`View.performHapticFeedback` sparingly.

## Accessibility (Android)

- Every interactive element has a meaningful content description or text label; icon-only buttons need `Modifier.semantics { contentDescription = … }`; decorative images `contentDescription = null`; `Modifier.clearAndSetSemantics` where children would be read confusingly; headings via `semantics { heading() }`.
- Touch targets ≥ 48dp; TalkBack traversal order logical (`traversalIndex` when needed); state described (`stateDescription`, `toggleable`/`selectable` semantics); custom canvas/gesture controls need equivalent actions and descriptions.
- **Font scale** up to 200%: use `sp` for text (never `dp` for text), avoid fixed-height containers (`heightIn(min=)`), test at largest font; support **Display size** and **Bold text**; use `Text` with `maxLines`/`overflow` where truncation is intended.
- Colour: contrast 4.5:1 text / 3:1 UI; don't rely on colour alone; test **high contrast text**; dark mode.
- Respect **Remove animations**, **TalkBack**, **Switch Access**, **Voice Access** names.
- Test with Accessibility Scanner + TalkBack on a device, and Compose accessibility tests (`composeTestRule` semantics assertions).

## Security and privacy

- Permissions: request dangerous permissions in context with rationale (`shouldShowRequestPermissionRationale`), never at cold start; handle "don't ask again" by deep-linking to app settings; use photo picker (`PickVisualMedia`) instead of broad storage; scoped storage only.
- **Keystore** for keys; EncryptedSharedPreferences/EncryptedFile/SQLCipher for sensitive local data; `FLAG_SECURE` on sensitive screens if the product calls for screenshot blocking; exclude sensitive data from auto-backup (`android:fullBackupContent`/`dataExtractionRules`).
- Network security config: cleartext disabled for all domains; debug-only overrides if needed (not shipped); certificate pinning optional; WebView loads allow-listed origins only, `addJavascriptInterface` avoided/validated, `setSafeBrowsingEnabled(true)`, no `file://` access to app files.
- Deep links / App Links: verified `assetlinks.json` on the domain; validate parameters; auth required on protected routes via server; don't take tokens from arbitrary URIs.
- Play Integrity API (optional, for abuse/root/tamper signals) — never the only auth control.
- Receivers/services exported only when required (with `android:permission`), explicit intents, PendingIntent `FLAG_IMMUTABLE`; no implicit broadcasts for sensitive data.
- `android:usesCleartextTraffic="false"`; `android:debuggable` false in release; `WebView.setWebContentsDebuggingEnabled(BuildConfig.DEBUG)` only in debug.
- Dependency reviews: check transitive deps and install-time permissions; minify; no ad/analytics SDK without updating Data Safety + consent.

## Play Console compliance

- **Data Safety form** must match actual collection/sharing per SDK (data types, purposes, encryption in transit, deletion request URL); update on every SDK/feature change (`privacy/README.md`).
- **Account deletion**: if the app creates accounts, Play requires an in-app and web deletion path (and a deletion URL in the listing) — implement it.
- **Target API level**: meets current Play requirement each year; test on current + previous Android versions.
- **Permissions declarations**: sensitive permission forms (all-files access, SMS, call log, location in background, exact alarms) need justification or aren't permitted; prefer alternatives (photo picker, WorkManager, FCM, approximate location).
- **Billing**: digital goods/subscriptions via Google Play Billing (no alternative payment flows except permitted programs/regions); clear price/period/trial disclosure; subscription management link; no misleading trial messaging.
- **Ads/ATT-equivalent**: Google's advertising ID policy — request/respect opt-out (AAID deletion/zeroing), disclose in Data Safety; no background location ads use.
- Store listing: accurate screenshots/description, content rating questionnaire, privacy policy URL live, Play App Signing enabled, test on Play internal track before production.
- Pre-launch report reviewed (crashes/accessibility warnings on real devices).

## Play Billing (subscriptions / one-time)

- Use the current **Play Billing Library** (v7+) with a server backend: query `ProductDetails` → launch billing flow → pass purchase token + product/sku id to backend → backend verifies via **Google Play Developer API** (`purchases.subscriptionsv2.get`/`products.get`) → grants entitlement idempotently → client acknowledges purchases within 3 days (or backend acknowledges) and handles pending purchases (`PENDING` state), real-time developer notifications (RTDN via Cloud Pub/Sub) for renewals/refunds/revocations (`payments/README.md`, `security/double-execution.md`).
- Handle `onBillingServiceDisconnected` (reconnect), `ITEM_ALREADY_OWNED` (query purchases/restore), `USER_CANCELED`, `SERVICE_UNAVAILABLE`; acknowledge/consume correctly (consume only consumables); query existing purchases on startup (`queryPurchasesAsync`).
- Subscription offer screen with localized price, period, trial, manage-subscription link (`https://play.google.com/store/account/subscriptions`); restore handled via `queryPurchasesAsync`.
- Test with license testers/internal track + test cards in Play Console; test renewal/cancellation/grace period/account hold.

## Push (FCM)

- Firebase Cloud Messaging: `FirebaseMessagingService` for data messages, notification channels created/updated at startup for Android 8+, POST_NOTIFICATIONS permission dialog at value moment (Android 13+), device token upload to backend keyed by user+device, invalidate on logout, handle token refresh, idempotent sends server-side.
- Notification channels: distinct for user-relevant categories (not one "default"); importance appropriate; respects DND; heads-up usage sparingly.
- Data payloads: no secrets/PII in display notifications (lock screen); validate deep-link data; payload size ≤ 4 KB.
- Test on real device with Play services; also test without Play services if targeting AOSP isn't required — don't assume.
- Alternative: WorkManager for deferrable background work (`PeriodicWorkRequest` min 15 min, constraints); foreground service only for user-visible ongoing tasks with a notification (Android 14+ foreground service types declared + justification); exact alarms only where the feature requires (`SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM` policy).

## Background work and lifecycle

- WorkManager for deferrable guaranteed-ish work (sync, uploads, cleanup): idempotent workers, backoff criteria, unique work names (`enqueueUniqueWork`), constraints (network), retries with `Result.retry()`.
- Foreground services: required type declaration (Android 14+), notification, stop on task end; avoid long-running services for what WorkManager can do.
- Doze/battery: no polling `AlarmManager`/timers when FCM or WorkManager fit; respect `PowerManager` idle; `processLifecycleOwner` for app foreground/background state.
- Save/restore state across process death (`SavedStateHandle`, `rememberSaveable`, persistent DataStore/Room); handle configuration changes without losing user input.
- Location/camera/Bluetooth release resources when the screen leaves composition (`DisposableEffect`), stop updates on background.

## Testing and CI

- **Unit tests (JUnit5/4 + kotlinx-coroutines-test + Turbine for Flow)** for view models/use cases/repositories/formatting; fake/mocked API (MockWebServer/OkHttp).
- **Compose UI tests** (`createAndroidComposeRule`, semantics/`testTag`) for critical screens/states; screenshot tests (Paparazzi/Roborazzi) for light/dark/large font.
- **Espresso/UIAutomator** for end-to-end critical flows (sign-in, core flow, deep link, settings) and **Maestro** optional for cross-platform flows.
- Make tests deterministic: `TestDispatcher`, fake clock, no live network; test release-ish build with R8 where relevant (`testReleaseUnitTest`/smoke on release build).
- **CI:** Gradle wrapper, `./gradlew test`, `lint` (Android lint + ktlint/detekt if configured), `assembleRelease` signed via secrets, version code auto-increment (`versionCode = ...` from CI run number / `-PversionCode`), upload `.aab` to Play internal track via Gradle Play Publisher/fastlane on tag; bundle release notes from changelog (`release/README.md`).
- Versioning: `versionName` semver, `versionCode` strictly increasing per upload; never reuse.
- Static: no hardcoded strings/colours lint failures; ProGuard mapping uploaded; Play pre-launch report reviewed.

## Android checklist

- [ ] Kotlin + Compose + Material 3; version catalog; Gradle wrapper/toolchain pinned; min/target SDK deliberate; R8 rules tested on release build.
- [ ] ViewModel + StateFlow UDF, coroutines structured, Flow lifecycle-aware, state survives process death, no main-thread IO.
- [ ] Edge-to-edge insets, WindowSizeClass adaptive layouts, predictive back, Material 3 colour/typography/motion, dynamic colour optional.
- [ ] TalkBack labels/semantics/order, 48dp targets, font scale 200%, contrast, animations removed respected; tested with Accessibility Scanner + Compose tests.
- [ ] Permissions in context + rationale, photo picker/scoped storage, Keystore-encrypted storage, network security config no cleartext, WebView restricted, exported components minimal, FLAG_SECURE on sensitive screens.
- [ ] Data Safety form + privacy policy URL accurate; account deletion (in-app + web) if accounts; target API current; sensitive permissions avoided/justified.
- [ ] Play Billing with server verification (purchasesv2 + RTDN), acknowledgement, pending/restore/owned handling, disclosures + manage link, tested with test cards.
- [ ] FCM: notification channels, POST_NOTIFICATIONS at value moment, token lifecycle, no PII in payloads; WorkManager idempotent unique work; foreground service types justified.
- [ ] JUnit + Turbine + Compose/screenshot + Espresso/Maestro tests in CI; lint/detekt clean; versionCode auto-incremented; signed AAB uploaded to Play internal track; pre-launch report reviewed.
