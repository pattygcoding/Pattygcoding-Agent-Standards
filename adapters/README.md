# Repo-Specific Adapters

This repo defines the baseline standards. Some stacks need a few concrete overrides so an agent doesn't invent conflicting conventions. Each adapter below is a short "apply these on top of AI Rules" sheet for a stack used in this account.

| Adapter | Stacks |
| --- | --- |
| [`rust-wasm.md`](rust-wasm.md) | Rust → WebAssembly web features (wasm-bindgen, wasm-pack, crates in browser apps) |
| [`dotnet-blazor.md`](dotnet-blazor.md) | .NET / ASP.NET Core, Blazor (WASM or Server), C# services |
| [`angular-django.md`](angular-django.md) | Angular frontends + Django / DRF backends |
| [`kotlin-minecraft.md`](kotlin-minecraft.md) | Minecraft mods (Kotlin/Java, Fabric + NeoForge multi-loader) |
| [`express-supabase.md`](express-supabase.md) | Express 4 + Postgres/Supabase + Paddle API (Takeoff Engine backend) |
| [`nestjs-firebase.md`](nestjs-firebase.md) | NestJS 11 + Firebase Admin + Zod + LLM (TesselMap backend) |

## How to use an adapter

1. Copy the adapter into the target repository as `AGENTS.md` (or link it from the repo README) so agents read it in context.
2. Keep the adapter short and specific: toolchain commands, layout, conventions, and the pitfalls of that stack — not a copy of the general rules.
3. If a repo's adapter conflicts with AI Rules, the adapter wins for that repo — note the exception in the adapter file so others understand why.
4. Add a new adapter when a new stack appears (PR with the checklist below).

## Adapter checklist

- [ ] Toolchain versions + exact commands for install, build, test, lint, format, run.
- [ ] Project layout and naming conventions specific to the stack.
- [ ] Testing approach and required test types for that stack.
- [ ] Top 5 stack-specific pitfalls (what agents get wrong here).
- [ ] How deployments/builds work (artifact paths, bundle sizes, WASM size limits, etc.).
- [ ] Security/API notes for the stack (CORS, CSRF middleware name, template escaping, serialization).
- [ ] Links back to the relevant general standards.
