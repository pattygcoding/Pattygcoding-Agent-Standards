# Adapter: Rust → WebAssembly

For Rust crates compiled to WASM and shipped in browser apps (wasm-bindgen / wasm-pack), e.g. language interpreters, formatters, game engines, simulations.

Baseline standards still apply: `security/`, `frontend/performance.md` (WASM sizes), `accessibility/`, `testing/`, `git-and-ci/`.

## Toolchain and commands

- Toolchain pinned with `rust-toolchain.toml` (channel + components: `rustfmt`, `clippy`, `wasm32-unknown-unknown`).
- `wasm-pack build --target web --release --out-dir <pkg-dir> --out-name <crate>` (or `wasm-bindgen-cli` via `cargo build --release --target wasm32-unknown-unknown`).
- Check what the repo actually uses (`wasm-pack`, `trunk`, `vite-plugin-wasm`, `wasm-bindgen` CLI) before adding tooling; don't introduce a second bundler flow.
- Commands to know and use: `cargo fmt --all -- --check`, `cargo clippy --all-targets --all-features -- -D warnings`, `cargo test`, `wasm-pack test --headless --chrome` (if set up), `cargo check --target wasm32-unknown-unknown`.
- If `wasm-opt` (binaryen) is in the pipeline, keep it in release scripts, not ad hoc.

## Project conventions

- `src/lib.rs` exposes a small `#[wasm_bindgen]` API surface; internals stay private. One module per concern (`lexer`, `parser`, `eval`, `render`) with unit tests alongside (`#[cfg(test)]`).
- JS interop boundary: accept/return plain JS types (`String`, `Vec<u8>`, `js_sys` types); no leaking Rust lifetimes across FFI. Errors cross the boundary as `Result<_, JsValue>` with a clear message string, or as a typed error code — never `panic!`/`unwrap()` on user input (a WASM panic aborts the module and shows as an ugly console error).
- **Avoid `unwrap()`/`expect()` on anything derived from user or JS input**; use `Result` + `?` and map errors at the boundary. `panic = "abort"` in release is fine only if input-triggered panics are eliminated and covered by tests.
- `serde-wasm-bindgen` for structured data instead of hand-rolled JSON parsing; `console_error_panic_hook` in dev builds only.
- No `unsafe` without a comment on the invariant; no global mutable state (`static mut` banned; use `thread_local!`/`RefCell` carefully or pass state explicitly).
- Memory: transfer large buffers with `Uint8Array` views (zero-copy where possible; `memory.buffer` views can detach — re-create views after any WASM call that can grow memory). Expose explicit `free()`/`dispose()` for long-lived objects; avoid `Box::leak`.

## Performance and size

- Compile with `opt-level = "s"`/`"z"`, `lto = true`, `codegen-units = 1`, `strip = true` in `[profile.release]` for shipped WASM; keep an eye on final `.wasm` size against the budget (`frontend/performance.md`: lazy-load the module, compressed target ≤ ~1–2 MB unless justified).
- Avoid pulling in `regex`/full `std` formatting crates for tiny needs; measure size before adding a dependency (`cargo bloat`).
- Long-running operations: callable in chunks or in a Web Worker so the main thread stays responsive; report progress; check for cancellation.

## Testing

- Native `cargo test` for pure logic (lexer/parser/eval/math) — fast, no browser. Keep all deterministic logic testable natively (no `web_sys` in core modules).
- Wasm-bindgen tests (headless browser) for the JS boundary: instantiate, call exports, verify types/errors.
- Snapshot/golden tests for parser/AST/rendered output; property tests (proptest) for parsers/formatters (round-trip, no panics on arbitrary input).
- Fuzz or at minimum a corpus of malformed inputs asserting graceful errors (no panic) — a panic in WASM kills the module for the session.
- JS-side integration test in the consuming app: load module, run a feature, assert UI output.

## Top pitfalls for agents

1. `unwrap()`/`panic!` on user input → module dies; always return errors across the boundary.
2. Holding a `Uint8Array` view across a WASM call that grows memory → detached buffer errors.
3. Adding heavy crates and blowing the WASM size budget; lazy-loading forgotten.
4. Using `wasm-pack` output paths that don't match the app's import path / Vite config; editing generated files.
5. Blocking the main thread with a synchronous WASM call on a big input.
6. Forgetting to rebuild the WASM package after changing Rust (`build` scripts) so the app tests stale artifacts.
