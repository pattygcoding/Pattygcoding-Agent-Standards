# Business Accounts and Access

The site is only as secure as the accounts that control it: the registrar, DNS, email, GitHub org, hosting, database, payment dashboard, and the humans holding keys to them. This is the boring checklist that prevents most "how did they get in?" incidents.

**Applies to:** every account that can change what is served, read customer data, move money, or send mail as the business — personal, LLC, and shared tooling accounts.
**Enforcement:** `manual` (quarterly access review) / `review` (new vendor or account added = this checklist) / `ci` where available (GitHub org settings, branch protection, secret scanning).

## Password manager and 2FA (non-negotiable)

- One password manager for the business (Bitwarden, 1Password, or equivalent), one vault per company, shared items through collections — **no passwords in chat, email, notes, or code**.
- **Passkeys or TOTP on every account** that supports it, starting with: GitHub org owners, email admin, domain registrar, DNS/CDN, cloud/host, Supabase/Firebase, Paddle, Resend/email provider, OpenRouter/AI provider, payment and bank accounts.
- **No SMS-only 2FA** on the critical accounts if TOTP/passkey is offered (SIM swap is a real path — see RT-12 and RT-14 in `red-blue-teams.md`). Where SMS is the only option, keep the number on a carrier account with a port-out PIN.
- Store **recovery codes** in the password manager or offline, not in the same inbox they recover.
- Use the password manager's **emergency access / break-glass** procedure; document it in the ops runbook (`../ops/README.md`).

## GitHub organization

- Enable **2FA requirement for all org members** (owners included); review outside collaborators and pending invitations quarterly.
- Roles: owners = 2 people maximum (or 1 owner + a break-glass owner); everyone else gets repo-level write only where needed. No personal repos with production deploy keys mixed into org repos.
- **Branch protection on `main`** for every deployed repo: require PR + review (or at least one approval for solo work), block force pushes and deletions, require status checks, require linear history, dismiss stale approvals.
- **Secret scanning + push protection** on the org; Dependabot alerts and security updates on; Actions allowed only from trusted sources with read-only default `GITHUB_TOKEN` permissions.
- **Environments** for production deploys with required reviewers where the repo hosts the live site/API; separate preview/staging credentials from production.
- Token hygiene: prefer short-lived `GITHUB_TOKEN` over PATs; any PAT (`gh`, `npm`, CI) is scoped `repo`/`write:packages` only where needed and expires; never commit one.
- Public repos (like this one and the standards repo) do not get org secrets; fork PRs never receive secrets or write tokens.

## Domain, DNS, and mail admin

- Registrar: **transfer lock on**, auto-renew on with a card that does not expire unnoticed, WHOIS privacy, **registrar account 2FA**, recovery email on a monitored mailbox, and registrar login listed in the access review.
- DNS provider: 2FA, least-privilege per zone, change log. Treat DNS edits as production changes: reviewed, documented, TTL known before the change (`../web/domains-and-dns.md`).
- Email: admin account 2FA/passkey, no catch-all to a personal inbox, aliases for `security@`, `legal@`, `billing@`, `postmaster@` that forward to a monitored mailbox or helpdesk; stale aliases removed.
- Email authentication managed and monitored: SPF, DKIM, DMARC (p=reject target), reporting address; access to the provider is in the quarterly review (`../email/README.md`).
- Hosting/CDN/Pages: deploy access only through the org, domain ownership verified, custom domain `CNAME` lives in the repo and matches the registrar.

## API keys, tokens, and secrets

- One key per service and per environment (dev / staging / prod); **never share a prod key with dev** (the RT-008 pattern in `red-blue-teams.md`).
- Keys live in the host secret manager / Infisical / GitHub Actions secrets — never in the repo, `.env` committed, a doc, a screenshot, or a chat.
- **Owner named per key** in the secret inventory (`docs/secrets.md` or the privacy processors doc): what it unlocks, where stored, last rotated, who can read it.
- **Rotation runbook:** revoke at the provider, issue new, update secret store, deploy, verify old key fails. Keep a `last_rotated` date; rotate on person departure, suspected leak, and at least yearly for the highest-privilege keys (service role, payment, mail, LLM).
- Client-side bundles are public: nothing privileged in `VITE_*`/`NEXT_PUBLIC_*`.
- If a key ever touched a git commit or a chat log, it is burned — rotate first, investigate after (`../security/pitfalls.md`).

## Least privilege inside the product

- Staff/admin role is a named role (`admin`, `support`, `billing`) with only the permissions that role needs; a "super admin" is a break-glass account, not the default.
- Admin views read only what a task requires; bulk export/download is a separate, logged permission.
- Every privileged action writes to an **append-only audit log** with who/what/when/before/after (see RT-15 in `red-blue-teams.md`).
- Impersonation ("view as user") requires a reason, is time-boxed, logged, and visible to the user in their security page.
- Service-role keys and database superuser access are held by the server, not by people's laptops; production database access goes through a read-only view or a reviewed console session.

## Joining, leaving, and quarterly review

- **New person/contractor:** named account (never shared), password manager invite, 2FA enrolled, role added explicitly, access recorded in the access list.
- **Leaving — same day:** disable the account, revoke sessions/tokens, rotate any shared secrets they touched, remove from GitHub org, DNS/registrar, host, Supabase/Paddle/Resend, and the password vault; check the audit log for activity in the final two weeks.
- **Quarterly access review:** for every service in the access list — who has access, what role, 2FA on?, last used? Remove anyone who no longer needs it; record the date and reviewer. This is also the offboarding-check evidence if a client or insurer asks.
- **Persona separation:** keep personal accounts (personal GitHub, personal email, personal phone) separate from business accounts where the service allows; at minimum, business-critical services (registrar, DNS, host, payment) are owned by the business identity or a dedicated owner, not a personal login that only one person can recover.

## Checklist

- [ ] Password manager in use for every business login; no shared passwords in chat/email.
- [ ] Passkey/TOTP on git host, email, registrar, DNS, host, database, payment, mail, and AI providers; recovery codes stored safely.
- [ ] GitHub org: 2FA required, owner count 1–2, branch protection on `main`, secret scanning + push protection, least-privilege Actions token.
- [ ] Registrar lock + auto-renew + 2FA; DNS provider 2FA and change log.
- [ ] SPF/DKIM/DMARC configured and monitored; monitored role aliases (`security@`, `legal@`, `billing@`).
- [ ] Secret inventory with owner, location, last rotation; per-environment keys; rotation runbook.
- [ ] Admin roles minimised; privileged actions audit-logged; impersonation time-boxed and visible.
- [ ] Joining/leaving checklists in the ops runbook; quarterly access review recorded with date and reviewer.
- [ ] Personal and business accounts separated on the critical services.
