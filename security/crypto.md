# Cryptography: Banned Algorithms, Safe Defaults, and Key Handling

Rules for hashing, encryption, randomness, tokens, and signatures. The failure mode is quiet: MD5/SHA-1 still "work", so legacy code survives until it's a breach. Use the platform's vetted primitives; don't invent crypto.

**Enforcement:** `ci` (grep for banned algorithms) / `test` / `review`.

## Banned outright

| Do not use | For | Use instead |
| --- | --- | --- |
| **MD5**, **SHA-1** (and MD5/SHA-1 "with salt", double hashing, HMAC-MD5/SHA-1) | passwords, tokens, signatures, integrity, anything security-relevant | Argon2id/scrypt/bcrypt for passwords; SHA-256/SHA-512 or HMAC-SHA-256 for integrity/MACs; SHA-256+ for file checksums |
| **SHA-256 / SHA-512 alone (unsalted, fast)** | password storage | Argon2id (preferred) / scrypt / bcrypt with per-user salt and tuned cost |
| **DES, 3DES, RC4, Blowfish (as cipher)**, **AES-ECB**, custom XOR/"encryption" | confidentiality | AES-256-GCM or ChaCha20-Poly1305 (AEAD, random 96-bit nonce, never reused) |
| **RSA PKCS#1 v1.5 encryption / RSA < 2048-bit**, **EC < 224-bit** | key exchange/signatures | RSA-3072+/ECDSA P-256/Ed25519; prefer TLS/library handshakes over hand-rolled schemes |
| **`Math.random()` / `random` / `rand()`** | tokens, nonces, OTPs, IDs, salts, session secrets | CSPRNG: `crypto.randomBytes`/`crypto.randomUUID`, `crypto.getRandomValues`, `secrets.token_bytes/urlsafe`, `crypto/rand` |
| **`==` / `===` on secrets** (MACs, tokens, signatures) | verification | constant-time compare: `crypto.timingSafeEqual`, `hmac.compare_digest`, `subtle.ConstantTimeCompare` |
| **Home-grown crypto / "obfuscation"** (base64, XOR, ROT13, custom JWT signing, hand-rolled password hashing, own AES-CBC + MAC construction) | anything | vetted libraries/platform primitives (libsodium, Node `crypto`, `bcryptjs`/`argon2`, framework sessions) |
| **`alg: none` / algorithm from the token / unverified `decode`** | JWTs | verify with fixed algorithm(s), issuer/audience/exp, secret/key from env (RS256/EdDSA for multi-service, HS256 only with strong random secret) |
| **Static IV/nonce, deterministic encryption, CBC without authenticated MAC** | encryption at rest/in transit | AEAD with random nonce, AAD for context binding; key rotation plan |
| **TLS < 1.2**, certificate validation disabled (`rejectUnauthorized: false`, `verify=False`, `InsecureSkipVerify`) | transport | TLS 1.2+/1.3, HSTS, default verification; pin only when you have a rotation plan |

Greppable: `createHash('md5'|'sha1')`, `hashlib\.(md5|sha1)`, `MessageDigest.*(MD5|SHA-?1)`, `Math\.random\(\)` near token/secret/otp/password, `alg.?none`, `rejectUnauthorized\s*:\s*false`, `InsecureSkipVerify`, `crypto\.createCipher\(` (legacy API), `aes-.*-ecb`, `createDecipher\(`, `md5(`.

## Passwords (if you store them at all — Paddle/Supabase Auth usually handles this)

- **Argon2id** (preferred; memory ≥ 64 MB, iterations ≥ 2–3, parallelism 1–2), **scrypt** (`N=2^15…2^17, r=8, p=1`), or **bcrypt** (cost ≥ 12) with a per-password random salt (libraries do this). Cost tuned so one verify takes ~100–300 ms on your server (bench on prod-class hardware; lower on small droplets but never below the minimums above).
- Never truncate passwords at 8 chars, never silently strip Unicode; allow length 12–128+ (NIST 800-63B: allow long passphrases, don't force composition rules, check breached-password lists where feasible, rate-limit attempts — `api/rate-limiting.md`).
- **Migrate legacy:** on successful login, if the stored hash is MD5/SHA-1/unsalted, rehash with the strong algorithm (rehash-on-login); never issue a token without rehashing. Don't "upgrade" by wrapping MD5 in SHA-256 as a long-term scheme.
- Never log passwords, hashes, reset tokens, OTPs, or auth headers (`observability/README.md`).
- **Common pattern in this account:** `bcryptjs` in Express (`takeoff-engine-backend`) with rounds in config — keep rounds ≥ 12 and never compare hashes with `===` (bcrypt's compare is timing-safe).

## Randomness and tokens

- **CSPRNG only.** `crypto.randomBytes(32)` (utf8/hex/base64url), `crypto.randomUUID()` for non-secret IDs, `crypto.getRandomValues` in browsers. `Math.random()` is predictable and banned for anything security-relevant (sessions, reset links, OTPs, API keys, invite codes, nonces, salts, CSRF tokens).
- **Entropy:** session/reset/API tokens ≥ 128 bits (≥ 32 random bytes before encoding); short numeric OTPs 6–8 digits with expiry (5–10 min), attempt cap, single use, and rate limits (`api/rate-limiting.md`); never reuse.
- **Storage of secrets:** store **hashes** of API keys, reset tokens, session IDs, OTPs (SHA-256 is fine for high-entropy random tokens; Argon2/bcrypt for low-entropy), never the plaintext; show the key once at creation; compare by hash + constant-time where applicable; expiry and revocation table.
- **Single use + expiry** on reset/verify/invite links; invalidate all sessions/tokens on password change or logout-everywhere where the product promises it (`security/pitfalls.md`).

## Encryption and transport

- **AEAD only:** AES-256-GCM (`aes-256-gcm`) or ChaCha20-Poly1305 via platform crypto; unique random 96-bit nonce per encryption (never counter-reuse with same key, never static IV); store nonce+tag with ciphertext; AAD = user/tenant/record id to prevent swapping ciphertexts between rows.
- **Don't encrypt what you don't need to store.** Prefer not storing secrets/PII; if you must, use provider-managed encryption (Supabase/Vault/KMS) and minimal app-level crypto. Never commit keys; env/secret manager only; key rotation plan + key id in ciphertext format.
- **Backups/exports** containing user data are as sensitive as the DB (`ops/README.md`, `privacy/README.md`).
- **Hashing vs encryption vs encoding:** checksums/integrity = SHA-256 (or HMAC-SHA-256 if authenticity matters); passwords = Argon2id/scrypt/bcrypt; reversible secrecy = AEAD; Base64/hex is **encoding, not encryption**.
- **File integrity:** compare SHA-256 (constant-time or hash-to-hash) when verifying uploads/plugins/downloads; don't trust MD5/SHA-1 checksums from third parties as security.
- **TLS everywhere:** enforce HTTPS (redirect + HSTS), TLS 1.2+ on the origin/CDN, verify certificates on outbound calls (`rejectUnauthorized` stays true), no mixed content, secure cookies (`Secure; HttpOnly; SameSite` — `security/csrf.md`).

## Supabase / platform notes

- Use **Supabase Auth** (GoTrue) for passwords — it uses bcrypt and never exposes `auth.users` hashes; don't build your own password table next to it. API keys/anon JWT are public by design; `service_role` key is a secret (server only — `database/row-level-security.md`).
- **JWT verification:** verify signature with the project's JWT secret/JWKS, check `exp`, `aud`, `iss`, `role`; never decode-without-verify to get `sub`; never accept `alg: none`; short-lived access tokens + refresh rotation where supported.
- **Paddle** handles card/payment secrets — never store card data (`payments/paddle.md`); webhook signing is HMAC-SHA-256 via SDK (`security/webhooks.md`).
- **Sessions (Express):** `express-session` with a strong random secret from env, `httpOnly`, `secure`, `sameSite`, rotating id on login; or JWT with fixed alg + revocation story; store session ids hashed server-side if persisted.

## Tests and review

- Unit tests: password hash is not `md5`/`sha1`/plain, verify accepts correct/rejects wrong, rehash-on-login path works; token generators produce ≥ 128-bit tokens and two calls never collide (sample); reset token single-use + expiry test; constant-time compare used (code inspection).
- Crypto misuse tests where possible: tampered ciphertext/AAD fails AEAD open; JWT with `alg: none`/wrong alg/wrong aud/expired rejected; cert verification enabled (config test).
- `grep`/SAST in CI (see list above) with an allowlist only for non-security uses (e.g. ETag/lookup cache keys, explicitly commented `// non-security cache key — not auth`). If a legacy MD5 exists for a non-security checksum, comment it and don't use it for anything auth/integrity-sensitive.
- Review question: "What breaks if this value is predictable / this hash is reversed / this signature is skipped?" If the answer is "nothing sensitive", fine; if it's auth/payment/data access, upgrade the primitive.

## Pitfalls

- SHA-256/MD5 for passwords "because hashing" — fast hashes crack at billions/sec on GPUs; salt doesn't fix speed.
- `Math.random()` for OTPs/API keys/reset links; `Date.now()`-seeded; predictable invite codes.
- Comparing secrets with `===` (timing oracle) or checking a hash with a lookup that leaks which part matched.
- `alg: none` / taking the algorithm from the token header / `jwt.decode()` used as auth.
- Reusing a nonce/IV, `aes-*-ecb`, padding-oracle-prone CBC-without-MAC, or "encrypting" with XOR/base64.
- Storing reset/API tokens in plaintext in DB or logs; no expiry, reusable links.
- `rejectUnauthorized: false` / `verify=False` "to make the internal call work" — fix certs/CA instead.
- MD5/SHA-1 file hashes from a download page used to verify a binary; HMAC-MD5 webhooks.
- Copy-pasting a "crypto" helper from Stack Overflow instead of using the library.
- Logging secrets in error reports/APM; including tokens in URLs (leak into referrer/logs).

## Checklist

- [ ] No MD5/SHA-1 anywhere security-relevant; passwords with Argon2id/scrypt/bcrypt (cost tuned) and salts; legacy hashes rehashed on login.
- [ ] All random values (sessions, tokens, OTPs, nonces, salts, invite codes, API keys) come from CSPRNG with ≥ 128-bit entropy for tokens; short OTPs have expiry/attempt cap/single use.
- [ ] Reset/API/session/OTP tokens stored hashed, single-use, expiring; secret comparisons constant-time.
- [ ] Encryption: AEAD (AES-256-GCM/ChaCha20-Poly1305), random nonce never reused, AAD bound, keys in secret manager with rotation; no ECB/CBC-without-MAC/XOR/base64 "crypto"; no custom crypto.
- [ ] JWT: fixed algorithm verify, signature+iss+aud+exp checked, no `alg:none`, no `decode`-as-auth; session cookies `Secure; HttpOnly; SameSite`; session id rotated on login.
- [ ] TLS 1.2+/1.3, HSTS, cert verification on outbound calls (`rejectUnauthorized` not disabled); secure headers.
- [ ] CI grep/SAST for banned primitives + tests for hashing, token expiry/single-use, AEAD tamper, JWT alg/exp rejection; legacy non-security hashes commented and isolated.
- [ ] No secrets/passwords/tokens/hashes in logs, error reports, URLs, or client bundles.
