# File Uploads and Untrusted Artifact Handling

Rules for any endpoint or feature that accepts files (CSV/XLSX/PDF/images/archives) or generates files from user data (exports, reports).

**Enforcement:** `test` / `review`.

## Upload validation

- **Validate by content, not by name.** Check the declared `Content-Type`, the file extension allow-list **and** the magic bytes/signature (`file-type`, `python-magic`) of the actual file; reject when they disagree. Never trust the client-supplied MIME or extension alone.
- Allow-list the types the feature genuinely needs; deny everything else. Reject executables, HTML/SVG (unless sanitised — SVG can carry scripts), scripts, and unknown binaries in image uploads.
- **Size limits at every layer:** reverse proxy/body-parser limit, application check, and per-type limits (e.g. images ≤ 5 MB, spreadsheets ≤ 25 MB) — enforced before reading the whole body into memory. Stream to disk/storage for large uploads; reject early on `Content-Length`.
- **Count and rate limits** (see `api/rate-limiting.md`); uploads are expensive and abused.
- **Archives (zip, xlsx, docx, gzip):** enforce limits on number of entries, per-entry uncompressed size, total uncompressed size, and compression ratio (**zip bombs**); reject nested archives by default; prevent path traversal (`../`, absolute paths, symlinks) when extracting — resolve to a temp dir and verify containment.
- **SVG/images:** re-encode raster images server-side (strips EXIF/metadata, neutralises embedded payloads); for SVG, sanitise or rasterise; cap pixel dimensions (decompression bombs).
- **Filenames:** never use the client filename as a path. Store under a generated id (UUID/content hash) + validated extension; sanitise display names; limit length; handle unicode/RTL safely. Keep the original name only as metadata.
- **Virus/malware scanning** for files shared with other users (or at least queue-scan + quarantine/quarantine state); a "pending scan" state in the UI; never auto-open on the server.
- **Temp files:** write to a dedicated temp dir, clean up in `finally`/on error/on schedule; never leave uploads in a web-served directory; never execute uploaded files or hand them to shell commands.
- **Storage access:** uploads live outside the webroot in object storage; download via authorised endpoint or short-lived signed URL after the normal ownership/tenant check (`security/multi-tenancy.md`). No public bucket. Random keys are not access control.

## Size limits everywhere (file size, body size, resource size)

Every layer that accepts bytes or does work needs an explicit ceiling, enforced **before** buffering/parsing, with the limit configured in one place (constants/env) and a `413 Request Entity Too Large` (or `400` with a clear message) when exceeded. A request with no size ceiling is a one-line DoS (`security/ddos.md`).

| Layer / input | Default ceiling (adjust per product) | Where enforced |
| --- | --- | --- |
| Proxies / CDN (nginx `client_max_body_size`, Cloudflare, load balancer) | 1–10 MB for HTML/API hosts; upload host only as high as the product needs | edge + origin |
| JSON/text API bodies (`express.json({limit})`, ASP.NET `RequestSizeLimit`, etc.) | 100 KB–1 MB | body parser per route (not just global) |
| Generic file upload (CSV/XLSX/images/docs) | 10–50 MB per file; avatars/attachments 2–10 MB | multer/streaming limit before reading full body |
| Streaming uploads | cap `Content-Length` when present, destroy stream at N bytes even if absent (chunked) | upload middleware |
| Archive entries (zip/xlsx/docx/pdf) | entries ≤ 1,000; per-entry uncompressed ≤ 50 MB; total uncompressed ≤ 200 MB; ratio ≤ 100:1; reject nested archives; page/cell/row caps (spreadsheets ≤ 50k rows / 200k cells, PDF ≤ 200 pages) | parser before extraction |
| Images | ≤ 8,000×8,000 px and ≤ 40 MP decoded; re-encode through a library; cap EXIF/ICC blobs | image pipeline |
| Strings / arrays / query params in a request | max length per field (e.g. name 200, description 10k, filters ≤ 20, ids per batch ≤ 100), page size ≤ 100 | validation schema |
| LLM features | input chars/tokens cap, max output tokens, max file chars per prompt, per-user/day spend cap | server before provider call |
| Outbound fetches / webhooks / scraping | 5–10 MB response, 5–10 s timeout, redirect cap ≤ 3, `Content-Length` precheck | HTTP client |
| Webhook payloads | 1–2 MB, content-type check, burst limit | webhook route |
| Database writes | max blob rows, batch insert sizes, statement timeout | repository/service |
| Per-user storage/quota | count + bytes quota, reject before write | storage/service |

Rules:

- **Enforce at multiple layers** (edge/proxy, body parser, route handler, parser, storage quota) and use the **lowest** limit that fits the product — don't just rely on the framework default. If the app is behind a proxy, set the proxy limit too or a 50 MB body will be buffered before your 1 MB check.
- **Check `Content-Length` when present, but don't trust only it** — chunked requests omit it; count actual bytes while streaming and abort at the ceiling; set a timeout on slow uploads (`security/ddos.md`).
- **Reject before expensive work**: size/type check before magic-byte/parse/hash/LLM. Never read the whole file into memory to "check its size". Stream to disk/storage or reject.
- **Parse caps independent of byte size**: row/cell counts, archive entries/ratio, image pixels, PDF pages, decompressed size, regex/backtracking caps, JSON depth/elements — a 1 MB zip bomb or 1 MB deep-JSON still kills you.
- **Same limits on exports/imports/APIs** (CSV import rows, bulk endpoints, batch sync), not just the upload form.
- **Test with a tiny limit** (configure 10 KB in tests) to prove the 413 fires before parse and the server stays healthy on a 100 MB/zip-bomb/deep-JSON payload; confirm the error body is standard + actionable (`api/README.md`), no stack, no hints.
- **Constants in one place** (e.g. `constants/inputLimits.ts` in the Takeoff Engine backend) with reuse in middleware, route config, tests, and docs — don't scatter magic numbers.

## Processing untrusted content

- Parsers run with timeouts and memory limits (separate worker/process for heavy or risky parsing); a bad file must not take down the API.
- Never pass uploaded content to `eval`, a shell, or a template engine unescaped; see `ai/llm-features.md` for prompt-injection when content goes to an LLM.
- HTML/PDF preview rendering: sanitise HTML, disallow remote fetches/JS, run renderers sandboxed; PDFs may contain JS/action links — don't execute, strip on re-export.
- Metadata/EXIF (GPS, author) removed from re-encoded images unless explicitly needed.

## Exports and formula injection (CSV/XLSX)

When exporting user data to CSV/TSV/XLSX for opening in Excel/Sheets/LibreOffice, cells starting with `=`, `+`, `-`, `@`, tab (`\t`), or CR (`\r`) can be executed as formulas (**CSV injection / DDE**):

- Prefix such cell values with a single quote `'` (or wrap and prefix per the format's escaping rules) before writing — apply to every string cell, including headers and user-supplied names/descriptions.
- Quote/escape properly (RFC 4180) — embedded quotes, separators, and newlines.
- Set UTF-8 BOM where Excel needs it; limit row count / stream large exports; don't export secrets/internal ids that aren't needed.
- For XLSX, write strings as inline/shared strings (never as formula cells); set cell type explicitly.
- Exports respect authorization/tenant scoping and are rate-limited/logged (they're bulk data extraction).

## Testing

- Valid file accepted; wrong extension rejected; mismatched content/extension rejected (magic bytes); oversized rejected before full read; unsupported type rejected.
- Archive traversal/bomb fixtures rejected safely; SVG with script neutralised; EXIF stripped on re-encode.
- Download URL for another user's/tenant's file rejected; public bucket access impossible.
- CSV/XLSX export of `=cmd|' /C calc'!A0`, `+1+1`, `-2`, `@SUM(1,1)` neutralised in the output.
- Parser timeout/memory cap: oversized or pathological file fails cleanly with error, worker stays healthy.
- Temp files cleaned up on success and failure.

## Checklist

- [ ] Content/extension/magic-byte agreement; allow-list; size limits at proxy + app; streaming for large files.
- [ ] Archive entry/size ratio limits and traversal-safe extraction.
- [ ] Images re-encoded (EXIF stripped); SVG sanitised; pixel limits; malware scan/queue for shared files.
- [ ] Generated storage keys + sanitised display names; no client path/filename used directly.
- [ ] Files stored outside webroot; downloads authorised (ownership/tenant) via signed URLs; temp cleanup.
- [ ] Parser isolation with timeouts/memory caps; no shell/eval/template on uploaded content.
- [ ] Export formula-injection neutralisation and proper CSV/XLSX escaping; exports scoped + rate-limited.
- [ ] Tests cover rejection paths, bombs, traversal, XSS/SVG, formula injection, cleanup.
