# Adapter: Kotlin/Java Minecraft Mods (Fabric + NeoForge Multi-Loader)

For Minecraft mods targeting multiple loaders from one codebase (the Modern-Lucky-Block / Modern-Orespawn style: shared common module + loader-specific entry points), plus Kotlin (Fabric) and Java mixins.

Baseline standards still apply: `git-and-ci/`, `testing/`, `design/` (in-game UI), `security/` (network packets, untrusted client input).

## Toolchain and commands

- Gradle wrapper committed (`./gradlew`); Java toolchain version pinned in `build.gradle(.kts)` (`java.toolchain.languageVersion`), Kotlin version pinned in `gradle.properties`.
- Multi-loader layout typically: `common/` (loader-agnostic code + mixins interfaces), `fabric/`, `neoforge/` (or the repo's names) sharing a `common` source set. Use the repo's existing modules/plugins (Architectury / MultiLoader-templates / NeoForge `neoforge.mods.toml` + Fabric `fabric.mod.json`).
- Commands (run the repo's Gradle tasks, not invented ones): `./gradlew build`, `./gradlew :fabric:build :neoforge:build`, `./gradlew runClient`, `./gradlew runServer`, `./gradlew runDatagen` (if datagen is configured), `./gradlew check` for tests/static analysis.
- CI builds every loader module with the pinned Java toolchain; artifacts (`*-fabric.jar`, `*-neoforge.jar`) produced by `build` are the deliverable.
- Version pins: Minecraft version, loader versions, Fabric API, NeoForge version, mappings (Yarn/Mojang/official) — from `gradle.properties`, never hard-coded in code; don't bump Minecraft/loader versions in an unrelated PR.

## Code conventions

- **Common-first:** game logic, registries (items/blocks/entities/effects), data classes, and serialization live in `common`; only loader-specific bootstrap/registration glue lives in `fabric/`/`neoforge/`. If logic needs loader APIs (events, networking, config), wrap behind an interface implemented per loader.
- **Registries:** use the loader's DeferredRegister/Registry helpers per module; never construct blocks/items outside the registry systems; IDs use the mod id namespace (`modid:block_name`). Keep registry names/IDs stable across releases (renaming breaks worlds).
- **Mixin discipline:** keep mixins minimal, `@Inject` at well-understood points with cancellable callbacks; avoid `@Overwrite`/`@Redirect` unless no alternative and documented; one mixin class per target concern; test on both loaders (mixins differ in mapping/refmap handling).
- **Data-driven over hardcoded:** recipes, loot tables, tags, models, advancements, lang files under `resources/data` and `resources/assets`; use datagen (`runDatagen`) where the repo does — don't hand-edit generated JSON unless the repo has no datagen.
- **Assets/lang:** `assets/<modid>/lang/en_us.json` is the source of truth for names/tooltips (all strings via translation keys — `i18n/`); no hardcoded English in tooltips/screens. Textures/models follow the resource pack layout; check missing texture/model warnings in client log.
- **Config:** loader-specific config registration (NeoForge `ModConfigSpec` / Fabric config lib per repo) with sane defaults and validation on load; don't crash on invalid/missing config — log a warning and fall back.
- **Networking:** custom packets validated server-side (never trust client positions/values), size limits, rate-limit/handle spam from clients (`security/`); followed by server-authoritative logic — client predicts, server decides. Only send what the other side needs.
- **Events:** subscribe via each loader's event bus in the loader module; common code exposes hooks/callbacks instead of referencing loader events directly.
- **Kotlin specifics (if Kotlin):** null-safety at the Java boundary (`Java` platform types), no platform-type abuse; data classes for DTO/codec data; avoid heavy Kotlin stdlib in hot tick loops if performance matters; use the repo's serialization (Mojang codecs or Gson).
- **Performance:** avoid allocation in tick/render paths; cache blockstate lookups; proper `BlockEntity` sync (only mark dirty on change, `setChanged`/`sync` correctly); no world-gen that blocks the server; benchmark-like reasoning for loops over entities.
- **Threading:** world/entity/block access on the server thread; use `server.execute(() => …)` / `server.execute` (per loader scheduler) from other threads; never touch client state from server code.

## Side-safety and crashes

- Guard client-only classes with per-loader client entry points (`ClientModInitializer`/`IModClientSetup`) so dedicated servers don't crash with `NoClassDefFoundError`; use loader-side-only annotations (`@Environment(EnvType.CLIENT)` on NeoForge, client initializer on Fabric).
- Handle missing/malformed NBT/registry data gracefully (log + skip, no crash on world load).
- Bump the mod version in `gradle.properties` per release; keep `mods.toml`/`fabric.mod.json` metadata in sync (mod id, version, dependencies, MC range).

## Testing and verification

- Unit tests for pure logic (math, loot/table parsing, utils) where the build allows (JUnit/Kotlin test in `common`); keep them fast and loader-independent.
- **Dedicated server test:** `./gradlew runServer` headless smoke with the mod installed — proves no client-class leakage and registries load on both loaders.
- **Client smoke:** launch `runClient`, load a world, verify registration/creative tab/models/recipes and create/use the new blocks/items; check log for warnings (missing textures, bad mixin, registry errors).
- Datagen outputs committed/match (recipes/tags/models) and reviewed in diff.
- Test on both loaders for every change that touches common code, mixins, or registration.
- For world-affecting changes (block states, NBT, IDs): note migration/compat implications — never silently change existing IDs or remove block states without handling old worlds.

## Top pitfalls for agents

1. Putting client-only code in `common`/main — crashes dedicated servers.
2. Hardcoding MC/loader/Fabric API versions or bumping them out of scope.
3. Renaming registry IDs or blockstates → breaks existing worlds.
4. `@Overwrite`/aggressive mixins instead of minimal `@Inject`; untested on the second loader.
5. Trusting client packet values (position, stack size) instead of validating server-side.
6. Touching the world from async/networking threads without scheduling on the server thread.
7. Hardcoded English text/tooltips instead of lang keys; missing model/lang entries.
8. Not running `runServer`/`runClient` smoke after registration changes.
