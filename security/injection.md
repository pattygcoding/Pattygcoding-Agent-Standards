# Injection and Unsafe Data Handling

> OS command building with user input has its own deep guide: [`shell-execution.md`](shell-execution.md) (argv arrays, no `shell:true`, allowlists, tests).

Injection happens when untrusted data is interpreted as code, commands, queries, or structure by a downstream system. Each injection type has the same shape — **keep data as data** via parameterisation, typed APIs, allow-lists, or escaping for the exact target language. XSS is covered in [`xss.md`](xss.md); upload/CSV export injection in [`file-uploads.md`](file-uploads.md).

**Enforcement:** `test` / `review` / `ci`.

## SQL injection

**Pitfall:** string-concatenated queries, `WHERE id = ${req.params.id}`, dynamic `ORDER BY ${sort}`, `LIKE '%${q}%'` built by interpolation, `IN (${ids.join(',')})`, ORM `.raw()` with interpolation, stored procedures built from concatenation.

**Correct approach:**
- Parameterised queries everywhere (`$1`/`?` placeholders; ORM query builder/Prisma/TypeORM/EF parameterise by default). Never interpolate values into SQL text.
- **Identifiers (column/table names, sort direction) can't be parameterised** — map them through an allow-list (`{asc:'ASC', desc:'DESC'}`, known column set); reject anything else.
- `LIKE` patterns: parameterise the pattern and escape `%`/`_` in user input if literal matching is intended.
- `IN` lists: build placeholders for the array length (`WHERE id = ANY($1)`) or use a typed array/temp table; don't join strings.
- Avoid dynamic SQL; if unavoidable (report builders), compose from a whitelist of fragments and parameterise values.
- Least-privilege DB role: app user can't `DROP`, has no superuser, no `pg_read_file`; separate migration role.
- Errors returned to clients are generic (no SQL text/schema in errors); log with request id only.
- **Tests:** payloads like `' OR 1=1 --`, `1; DROP TABLE users;`, `' UNION SELECT …`, `\'`, `%27` in every parameter; sort/filter params with `id; DROP` rejected by allow-list; assert query plan/parameterised statement in tests where feasible; DAST/static scan for string-built SQL.

## NoSQL / ORM operator injection

**Pitfall:** MongoDB/query-object injection — `{ "email": {"$ne": null} }` or `{"$gt": ""}` passed straight from JSON body into `findOne`, allowing auth bypass or data exfiltration; ORM `.where` receiving an object with unexpected operators from the request; mass assignment of fields like `role`, `isAdmin`, `tenantId`, `plan`.

**Correct approach:**
- Validate/cast the request body to a schema (Zod/Pydantic/class-validator) and build the query from **explicit fields with expected types** — never pass `req.body`/`req.query` objects directly as a filter.
- Coerce strings/numbers/arrays; reject objects where a scalar is expected; strip `$` operators from keys or reject keys starting with `$`/containing `.` in user-supplied objects.
- **Mass assignment:** whitelist assignable fields per endpoint (DTOs), never spread the request into an entity (`Object.assign(user, req.body)`); set server-owned fields (`id`, `role`, `tenant`, `createdAt`, `credits`) explicitly from server logic.
- Mongo `$where` / JS execution disabled; regex inputs escaped (`escapeRegExp`) and length-capped (ReDoS).
- Tests: `$ne`/`$gt`/`$where` payloads rejected/treated as literal strings; `role: "admin"`/`isAdmin: true` in body ignored; unknown fields stripped.

## OS command injection

**Pitfall:** `exec("convert " + filename)`, `child_process.exec` with interpolation, `shell=True` with user data (Python), backticks in shell scripts using `$USER_INPUT`, passing uploaded filenames to `spawn`/`exec`, image/PDF tools called with user-provided options.

**Correct approach:**
- Avoid invoking a shell: `execFile`/`spawn` (Node, array args, `shell:false`), `subprocess.run([...], shell=False)` (Python), `ProcessBuilder(List)` (Java). Never `shell: true`/`shell=True` with user input.
- **Allow-list the executable** (constant path) and validate every argument shape (IDs are UUIDs, numbers parse as numbers); reject args starting with `-` that could be interpreted as flags (option injection) — use `--` terminator and validate.
- Prefer doing the work in-process (libraries) over shelling out; if shelling out is required, run with a restricted working dir, timeout, min env, and no network where possible.
- Never pass user-supplied filenames directly; use generated paths and pass them as arguments, not via string parsing.
- Tests: payload `; rm -rf /`, `$(whoami)`, `` `id` ``, `| cat /etc/passwd`, `&& curl …`, `--option=…` are treated as literal data or rejected; no shell metacharacters executed.

## Template injection (SSTI)

**Pitfall:** rendering user input as a template (Jinja2/Handlebars/EJS/Go template/Twig/Mustache with dynamic template compilation), `renderTemplate(userInput)`, sending user Markdown through a template engine with `{{ }}` evaluation.

**Correct approach:**
- Never compile templates from user input. Templates are code in the repo; user data is only passed as variables and auto-escaped by the engine.
- Use engine escaping by default; `|safe`, `{{{ }}}`, `{!! !!}`, `noEscape` only on trusted, already-escaped content with a comment.
- If a feature needs user-defined formatting, use a strict allow-listed mini-format (tokens like `{name}`, separated from any evaluation) — never full template eval.
- Tests: `{{7*7}}`, `<%= 7*7 %>`, `${7*7}`, `#{7*7}` in every user field render literally; no template re-evaluation from stored content.

## SSRF (Server-Side Request Forgery)

**Pitfall:** the server fetches a user-supplied URL — webhook test, image import, PDF-from-URL, "preview link", LLM tool browsing — and the attacker points it at `http://169.254.169.254/latest/meta-data/` (cloud metadata), `http://localhost:6379` (internal Redis), `file:///etc/passwd`, `gopher://`, or internal admin endpoints; redirects bounce to internal hosts.

**Correct approach:**
- Avoid fetching arbitrary URLs. If a feature requires it: **allow-list** destinations (schemes `https` only; hostname allow-list or block-list of private ranges) after resolution.
- Resolve the hostname to IPs and reject private/loopback/link-local/metadata ranges (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`, `fe80::/10`) — and re-check after every redirect (disable redirects, handle manually, validate each hop).
- Disable unused schemes (`file:`, `gopher:`, `ftp:`), set connect/read timeouts, response size cap, no credentials/cookies forwarded, no proxy env used for these calls.
- Isolate fetching in a separate egress-restricted worker/network/proxy that can only reach the public internet (no metadata endpoint access). For cloud metadata, require auth header (IMDSv2) and keep network ACLs.
- Don't return raw upstream bodies to the client (confused deputy/data exfil); return sanitised metadata only.
- Tests: `http://169.254.169.254/`, `http://localhost:…`, `http://127.0.0.1`, `file:///etc/passwd`, DNS name resolving to private IP (rebinding), redirect to internal URL — all rejected.

## Path traversal and unsafe file paths

**Pitfall:** `res.sendFile(req.query.file)`, `fs.readFile(path.join(uploadsDir, userFilename))` where filename is `../../etc/passwd` or URL-encoded `%2e%2e%2f` / `..%5c`, zip extraction with `../` entries, writing logs/exports using user-supplied names.

**Correct approach:**
- Never use user-supplied paths. Use generated ids as the stored name, keep the display name as metadata.
- Resolve paths (`path.resolve(base, candidate)`), verify containment (`resolved.startsWith(base + path.sep)`), reject absolute paths, `..`, null bytes, and Windows separator tricks; normalise before checking; handle symlinks (don't follow / check `realpath`).
- `sendFile`/static middleware: root pinned to the intended dir, path relative and validated; never pass user input as root or filename.
- Archive extraction: validate entry names (no absolute, no `..`, no symlinks), extract into fresh temp dir, enforce limits (`file-uploads.md`).
- Tests: `../`, `..%2f`, `..\\`, `%2e%2e%2f`, absolute `/etc/passwd`, null byte `file.txt%00.png`, symlink — all rejected or resolved to nothing.

## Header, log, and CRLF injection

**Pitfall:** user input into response headers (`Location`, `Set-Cookie`, custom headers), email headers (`Subject`, `From`, `To`), HTTP request headers to upstreams, log lines — containing `\r\n` to split headers/inject new ones (CRLF injection), or newlines to forge log entries.

**Correct approach:**
- Reject or strip CR/LF/NUL from any value used in headers, and use framework-safe header APIs; never build raw header strings.
- Redirect `Location` values validated (internal path/allow-listed URL, no CRLF).
- Email: use provider SDK/structured API, not manual header concatenation; validate addresses; encode display names (header injection → spam/relay abuse).
- Logs: structured JSON logs with user data as values (not concatenated into the message); escape newlines in any string written to plain-text logs (`observability/README.md`).
- `Set-Cookie` values never derived from raw input (cookie tossing); use signed/opaque values.
- Tests: `\r\nX-Injected: 1` in redirect param, email subject, header-bound input → rejected/encoded, no new header appears.

## Deserialisation and object/JSON pitfalls

**Pitfall:** `JSON.parse` into an object then trusting its shape/prototype; `Object.assign(target, untrusted)` → **prototype pollution** (`__proto__`, `constructor`, `prototype` keys); YAML `load` (unsafe) / Python `pickle` / Java native deserialisation / PHP `unserialize` / `node-serialize` on untrusted data → RCE; loose equality/type coercion leading to auth decisions (`"0" == false`).

**Correct approach:**
- Schema-validate parsed JSON and build typed objects with explicit fields; don't merge arbitrary objects into config/state.
- Reject/strip `__proto__`, `constructor`, `prototype` keys in recursive merges/path-set helpers; use `Object.create(null)` or `Map` for arbitrary key data; consider `Object.freeze` on config.
- Never deserialise untrusted data with formats capable of code execution; if you must exchange objects, use JSON + schema (or signed/encrypted payloads from a trusted party) and keep libraries patched.
- Avoid `eval`/`new Function` for JSON-like input (use `JSON.parse`); don't `eval` configs/feature flags.
- Compare/prefer strict equality; validate types before logic (`typeof`, schema).
- Tests: `{"__proto__":{"isAdmin":true}}` in merge/patch endpoints doesn't pollute; `constructor.prototype` payload rejected; YAML/pickle payloads refused.

## Other injection classes to keep on the radar

- **LDAP / XPath injection** — if a directory lookup or XML query is built from user input: escape per spec or use parameterised APIs; validate input charset.
- **Formula injection (CSV/XLSX)** — covered in `file-uploads.md`: prefix `'` on cells starting with `= + - @ \t \r`.
- **ReDoS (regex denial of service)** — user-supplied regex (search features) or catastrophic patterns on long input: don't accept raw regex from users; cap input length; use safe-regex checks/timeouts; use linear-time regex engines where available.
- **XXE (XML external entity)** — disable external entity processing/DTD when parsing XML/XLSX/SVG/Office files (`defusedxml` in Python; `libxml` `NONET`); don't resolve external entities.
- **Prompt injection (LLM)** — content treated as instructions; covered in `ai/llm-features.md`: delimit untrusted content, state it's data, validate model output, never execute it, tool allow-lists + human confirmation.
- **Log/data exfiltration via errors** — covered in `observability/README.md` and `security/README.md` (no PII/SQL/stack in responses or logs).
- **Open redirect** — covered in `security/README.md` + `web/README.md` §5; validate `next`/`redirect` against internal-path allow-list.
- **Cache poisoning / response splitting** — don't cache responses keyed on attacker-controlled headers; validate forwarded headers at trusted proxies only.
- **Subdomain takeover** — dangling CNAMEs/DNS records to unclaimed services; review DNS records when removing hosts (ops).
- **Insecure randomness** — tokens/passwords/OTP must use CSPRNG (`crypto.randomBytes`/`secrets.token_urlsafe`), not `Math.random`/timestamp; UUIDs for ids not secrets.

## The general approach (apply to any new sink)

1. **Identify the interpreter** the data enters (SQL, shell, template, HTML, URL, header, filesystem, regex, YAML, LLM prompt, CSV).
2. **Ask what the data can control.** If it controls structure (identifiers, flags, operators, paths), you need an allow-list, not quoting.
3. **Use the escape/parameterise mechanism built for that context** — don't hand-roll.
4. **Validate the shape at the boundary** (schema, type, length, charset, range) as defence in depth; reject unknown fields.
5. **Fail closed** with a generic error; log the attempt with a request id, not the payload.
6. **Write the malicious-input test** at the same time as the feature (payload list above per class).
7. **Review the whole data flow** — storage → read → render → export → logs — not just the endpoint you're editing.

## Testing approach

- **Unit tests per sink** with the payload corpus listed under each class; assert literal handling or rejection (not just "no crash").
- **API integration tests** for each endpoint accepting free-form input: body schema bypass (`$ne`, `__proto__`), sort/filter tampering, path params with `../`, redirect params with external URL, URL-fetch params with metadata/localhost, header inputs with `\r\n`.
- **E2E**: search/comment/profile fields with script payloads render inert; download/export paths refuse traversal.
- **Static checks**: grep/lint for `exec(`, `shell=True`, template-from-user, `.raw(` with `${`, `dangerouslySetInnerHTML`, `eval(`, `pickle.loads`, `yaml.load` (vs `safe_load`), `innerHTML`.
- **Dependencies/DAST**: `npm audit`/`pip-audit`; optional OWASP ZAP/nuclei baseline in staging.

## Checklist

- [ ] All SQL parameterised; identifiers/sort via allow-list; least-privilege DB role.
- [ ] No pass-through of request objects into ORM/NoSQL filters; DTO whitelists assignable fields; server-owned fields set server-side.
- [ ] No shell execution with interpolation; `shell:false` + arg arrays + allow-listed binary/args; option injection handled.
- [ ] No user-supplied templates; engine autoescaping on; `safe` overrides commented.
- [ ] Any server-side URL fetch: scheme/host allow-list, private/metadata IP blocking at every redirect hop, timeouts, egress isolation.
- [ ] File paths never user-controlled; resolve + containment check; archive entries validated; symlinks/nul bytes rejected.
- [ ] CR/LF rejected in headers/email/log values; structured logs; redirect targets validated.
- [ ] JSON validated against schema; `__proto__`/`constructor`/`prototype` rejected in merges; no unsafe deserialisation; no `eval` on data.
- [ ] XML parsing disables DTD/external entities; no user regex without length cap/safety check; CSPRNG for tokens.
- [ ] Malicious-input tests exist per class for every new sink; static checks in CI; review covers full data flow (store → render → export → log).
