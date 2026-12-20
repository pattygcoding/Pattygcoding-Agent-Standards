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
