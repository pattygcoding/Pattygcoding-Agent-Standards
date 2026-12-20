# Email Compliance (Promotional and Transactional Mail)

Rules and defaults for any email or SMS the apps send — newsletters, product announcements, launch notes, "check out this feature", receipts, and transactional notices. Getting this wrong is a legal risk and a deliverability problem (spam traps, blacklists).

## The physical address rule (CAN-SPAM, US)

**Every promotional email must include a valid physical postal address of the sender.** This is a hard requirement of the US CAN-SPAM Act (15 U.S.C. § 7704(a)(5)) — not a best practice. It can be a street address, a P.O. box, or a private mailbox registered with a commercial mail-receiving agency (e.g. a registered agent or UPS Store box). It must be a real, monitored address where the sender can receive mail — not a placeholder, not "123 Main St".

What else CAN-SPAM requires for commercial email:

1. **Accurate header information** — "From", "To", "Reply-To", and routing information must be truthful; no forged domains.
2. **Non-deceptive subject lines** — the subject must reflect the content of the message.
3. **Identify the message as an advertisement** — clear and conspicuous notice that the message is an ad (a line in the footer is sufficient; a "Promotional" label or text like "This is a promotional email from …").
4. **A valid physical postal address** of the sender (above).
5. **A clear and conspicuous opt-out mechanism** — a working unsubscribe link (or reply-to-unsubscribe instructions) that is easy to find. You may also include a preference centre.
6. **Honour opt-out requests promptly** — within **10 business days** of receipt; the request must be processed at no cost to the recipient and without requiring any information beyond an email address. Keep the opt-out mechanism working for at least **30 days** after sending the message.
7. **No address harvesting / no selling lists** — don't use purchased or scraped lists; recipients must have given their address to you (or you obtained it with their consent through a promotion).

**Transactional or relationship messages** (password resets, order receipts, security alerts, account notices, delivery updates with no marketing) are largely exempt from the ad-label and opt-out requirements, but **still need accurate headers** and, in practice, should also carry the sender's postal address and a clear sender identity. Don't disguise marketing as transactional — the primary purpose test looks at content, not just the label.

## Default footer for promotional email

Every marketing/promotional email ends with this structure (HTML and plain-text alternative):

```text
—
Patty G Technologies LLC
[Street address or registered mailbox]
Orlando, FL 32820
United States

You received this email because you signed up for updates at example.com.
Unsubscribe: https://example.com/unsubscribe?token=…
Manage preferences: https://example.com/preferences?token=…

This is a promotional email from Patty G Technologies LLC.
```

- **Put the address and unsubscribe link in both the HTML and the plain-text part.** Don't hide the unsubscribe link in tiny low-contrast text or behind a link that requires login to discover.
- Use the address configured for the sending entity (LLC registered/business address or a mailbox that receives mail). Don't publish a home address unless that's what you intend; a registered agent or commercial mailbox is fine.
- Keep the footer readable at small sizes — contrast and size matter for both compliance ("clear and conspicuous") and accessibility (see `accessibility/`).

## Opt-out mechanics

- **One click must work.** The unsubscribe link should take the user to a page with a single button (ideally a server-side GET or POST that marks the address unsubscribed immediately, no login wall). Requiring "enter your email to confirm you want to unsubscribe" is a CAN-SPAM violation.
- **Signed tokens** — unsubscribe links carry a signed token (HMAC of email + list + expiry, or a random per-subscriber id) so they can't be used to unsubscribe arbitrary addresses. Don't encode raw email in the URL in clear text.
- **Suppression list** — honour opt-outs in a central suppression list checked at send time, not just in one campaign's audience. Keep the suppression record after the user deletes their account (keep the minimum required — the email hash — to stay compliant).
- **List-Unsubscribe headers** — add `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click` (RFC 8058) for marketing mail so mail clients show a native unsubscribe button; make the underlying endpoint do the same thing as the footer link.
- **Immediate effect** — suppress on receipt rather than waiting for a batch job; if a batch is in flight, check the suppression list right before send.
- **Preference centre** optional but good UX: per-topic toggles plus "unsubscribe all".
- **Transactional vs marketing separation** — an unsubscribe from marketing must not stop password resets/receipts, and vice versa; use separate send streams and flags.

## Other jurisdictions (if you email outside the US)

- **EU / UK (GDPR + ePrivacy / PECR):** marketing email requires prior **opt-in consent** for most recipients (soft opt-in limited to existing customers and similar products, with opt-out). Consent must be recorded (timestamp, source, wording), and every email needs the consent-withdraw link plus sender identity and address. No pre-ticked boxes.
- **Canada (CASL):** **express or implied consent** required, sender identification plus a physical mailing address and unsubscribe mechanism, honour opt-out within **10 business days**. Implied consent expires (e.g. 2 years after a transaction).
- **Australia (Spam Act):** consent-based, identify the sender, functional unsubscribe honoured within 5 business days.
- **When in doubt:** treat everyone as requiring explicit opt-in and include address + unsubscribe in every email. It satisfies all of the above.

## SMS / text promotions (if added later)

- Similar consent rules (TCPA in the US: prior express written consent for marketing texts), plus sender identity, opt-out keyword (`STOP`), frequency disclosure, and a support number. Keep SMS strictly opt-in and separate from email consent.

## Implementation checklist

- [ ] Sending domain configured with SPF, DKIM, DMARC (`p=none`→`quarantine`→`reject`); From address is on that domain.
- [ ] Every promotional template includes: sender identity, postal address, "promotional" notice, working unsubscribe link, preference link (optional).
- [ ] Unsubscribe link is signed/opaque, works with one click, no login required, no further info required.
- [ ] Suppression list central and checked at send time; honours opt-out within 10 business days (target: immediately).
- [ ] Suppression keeps email hash after account deletion.
- [ ] Transactional emails (receipts, resets, security) are a separate stream and unaffected by marketing unsubscribe; still include sender name/address.
- [ ] `List-Unsubscribe` + `List-Unsubscribe-Post: List-Unsubscribe=One-Click` set on marketing mail.
- [ ] Opt-in consent stored with timestamp, source, and wording for EU/CA/UK recipients; no pre-ticked boxes; soft opt-in used only where permitted.
- [ ] No purchased or scraped lists; all recipients gave the address to you.
- [ ] Plain-text version contains the same footer.
- [ ] Tests: unsubscribe token valid/invalid/expired; suppression respected on next send; transactional still sent after marketing opt-out.

## Tests to write

- Unsubscribe link marks recipient unsubscribed and the next campaign send skips them.
- Tampered/expired token is rejected (and cannot unsubscribe another address).
- One-click POST endpoint (`List-Unsubscribe-Post`) works without auth/cookies.
- Marketing email rendering test asserts the footer contains the physical address, unsubscribe URL, and promotional notice.
- Transactional email is still delivered after marketing opt-out.

## Anti-patterns

- Sending promotional email with no postal address ("we're a small project, it'll be fine" — it isn't, and flush spam complaints tank deliverability).
- Using a made-up or unreachable address.
- Burying unsubscribe in 6px grey text or behind a login page, or making the user email you to opt out.
- Continuing to send after an opt-out because the suppression list is per-campaign instead of global.
- Disguising marketing as a "service update" to avoid the rules.
- Buying email lists.
