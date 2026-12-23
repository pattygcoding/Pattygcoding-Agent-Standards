# Domains, DNS, TLS, and Email Authentication

Hosting a site means owning names, records, and certificates that can take the site down or hand it to someone else if they lapse. These are the rules for the domain layer, from registrar to DMARC.

**Enforcement:** `manual` (initial setup and quarterly review) / `ci` (DNS record tests where a zone file or Terraform lives in the repo, link/domain checks) / `review` (any DNS change is a reviewed change).

## Registrar and domain lifecycle

- **Auto-renew on**, card on file kept current, and expiry put in the ops calendar 60 days ahead (people lose domains to expiry, not to hackers).
- **Transfer lock (clientTransferProhibited)** and **registrar 2FA**; recovery email on a mailbox the business controls.
- WHOIS privacy on; registrant email is a monitored business address, not a personal inbox nobody checks.
- Document every domain and what it points to in `ops` or the repo (`docs/domains.md`): apex, `www`, `api`, `staging`, `admin` if any — owner, purpose, hosting target.
- Lookalike and expired-domain checks before launch: does a hyphenated/punycode/alternate-TLD twin already exist? Is an old domain for the brand parked and pointing somewhere hostile? Do not run a promotional campaign on a domain you do not own.

## DNS

- DNS provider account in the access list with 2FA and least-privilege per zone (`../security/accounts-and-access.md`).
- **DNS changes are production changes:** make them in a PR if the zone is in code, or write down what changed, why, and when in the runbook. Know the TTL before the change; lower TTL to 300 s a day before a planned cutover, raise it back after.
- No wildcard records unless the wildcard is deliberate and documented; audit every `CNAME` for **dangling targets** (a `CNAME` to a service you no longer use is a subdomain takeover — see RT-18 in `../security/red-blue-teams.md`).
- For GitHub Pages/custom hosts: keep the `CNAME` file in the repo and in DNS in sync; verify ownership in the host's dashboard so nobody else can claim the domain on the same host.
- Mail-related records live with the domain config and are reviewed by the same rule: **SPF** (one record, include only current senders, `~all`→`-all` once verified), **DKIM** (provider keys, rotate), **DMARC** (`v=DMARC1; p=none` → monitor `rua=` → `p=quarantine` → `p=reject`; set `fo` and `pct` deliberately), **MX**, and **CAA** restricting certificate issuers to the ones you actually use (Let's Encrypt, host, Cloudflare).
- DNSSEC: enable where the registrar and DNS provider both support it cleanly; if not, note it as a known gap rather than half-enabling it and breaking resolution.
- Keep a **DNS monitoring** check (external) on the apex, `www`, and the API hostname: resolution, record diff, cert expiry. A monitor on the CDN alone does not catch a DNS hijack or a deleted `CNAME`.

## TLS and certificates

- HTTPS everywhere with HTTP→HTTPS 301; no mixed content (fonts, images, scripts all `https://`, no protocol-relative URLs).
- Automated certificate renewal (host-managed or ACME) with expiry alerting at 30/14/7 days; no manual yearly renewal on a desktop reminder.
- **HSTS** after HTTPS is verified: start short (`max-age=86400`), confirm all subdomains work over HTTPS, then raise to `max-age=31536000; includeSubDomains` (and `preload` only if the whole domain group is HTTPS-only forever). Never send `includeSubDomains` while an HTTP-only internal subdomain exists.
- Minimum TLS 1.2 (1.3 preferred); disable old ciphers/protocols at the host/CDN.
- Local development and internal tools also use HTTPS or an explicitly scoped exception, never a disabled certificate check (`NODE_TLS_REJECT_UNAUTHORIZED=0` is a review-blocker; see `../security/crypto.md`).

## Hosting, CDN, and cache

- The origin is hidden behind the CDN/WAF where available and only accepts traffic from the CDN ranges plus trusted admin paths (`../security/ddos.md`).
- Cache policy: HTML short-TTL or revalidated; hashed assets immutable; **after a deploy, verify the new asset hash/title is served** — stale HTML with new CSS is a classic (`../web/README.md` §8). Asset URLs carry a version/hash so a cache purge is not the only lever.
- CDN/WAF settings (SSL mode, Always Use HTTPS, HSTS, Bot Fight, redirect rules) live in a documented place; screenshot or export the zone after changing it.
- GitHub Pages/marketing hosts: no custom domain left unverified, no staging branch published to the same hostname, no `404.html` leaks of internal paths.

## Email authentication (sending and receiving)

- Every domain that sends mail (transactional, support, marketing, forms) has SPF + DKIM + DMARC aligned. Use a sending provider that handles DKIM rotation and reply tracking without rewriting links to a lookalike domain.
- Transactional links use your own domain, not a third-party shortener; `From:` is your domain, `Reply-To:` is a monitored mailbox; no user-controlled content in headers (`../email/README.md`).
- DMARC reporting (`rua=`) goes to a mailbox or reporting service that someone reads at least monthly; the report is how you learn someone is spoofing you.
- Inbound: SPF/DKIM/DMARC results available to the mail flow; quarantine or reject failures; alert on new sending sources.
- Aliases: `security@`, `legal@`, `billing@`, `abuse@` exist and are monitored (or forward to a helpdesk) — see `../legal/README.md` and the vulnerability disclosure page in `vulnerability-disclosure.md` if you publish one.
- Form-to-email and password-reset senders are in the same SPF/DKIM setup; test deliverability after DNS changes (`../web/README.md` §7).

## Checklist

- [ ] Domain auto-renew + transfer lock + registrar 2FA; expiry reminder in the ops calendar.
- [ ] Domain inventory documented (apex, `www`, `api`, staging): purpose, host, owner, DNS target.
- [ ] DNS changes reviewed/documented; TTLs planned; no undocumented wildcards; dangling CNAMEs checked quarterly.
- [ ] GitHub Pages/static host custom domain `CNAME` in sync and ownership verified.
- [ ] SPF, DKIM, DMARC configured for every sending domain; DMARC progress recorded; `rua` mailbox monitored.
- [ ] CAA records restrict issuers; DNSSEC enabled or gap recorded.
- [ ] TLS 1.2+/1.3, HTTP→HTTPS 301, HSTS after verification (no `includeSubDomains` with HTTP subdomains), automated renewal + expiry alerts.
- [ ] Origin hidden behind CDN/WAF; cache policy documented; deploy verified by asset hash.
- [ ] External DNS/uptime/cert monitor on apex, www, and API host; alerts reach a human.
- [ ] Lookalike/expired-domain check done before launch and re-checked at each access review.
