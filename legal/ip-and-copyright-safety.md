# Copyright Trolls, IP Risk, and Practical Defenses

Copyright a small business and indie developer actually runs into — the demand-letter industry (PicRights, Copytrack, Getty, Higbee, Strike 3), creator-culture enforcers (ViralHog/Jukin, Nintendo, Disney, Toho, King), and font/software license audits (Monotype, Oracle) — plus what to do so none of them can cost you real money.

**This is engineering/risk guidance, not legal advice.** Real demand letters, DMCA claims, or cease-and-desists go to counsel (and the LLC's insurer) before you reply. But almost all of this risk is avoided before launch by how assets, names, and code enter the repo.

**Enforcement:** `review` / `test` / `ci` (asset provenance check).

## Who sends the letters (know the shape of the threat)

- **Stock-image crawlers — PicRights, Copytrack, Getty Images, Shutterstock, Masterfile.** Automated reverse-image crawls match a web page image to a stock asset, then send a retroactive licensing demand (hundreds to low thousands of dollars) with a deadline. Often they hit one hero image or a blog thumbnail from years ago. **Aggressive demand ≠ strong claim**: they must prove the image, the registration/licence, and your use; many letters rely on fear and an unreasonable deadline.
- **Adult/porn copyright plaintiffs — Strike 3 Holdings**, plus older operations like **Prenda Law / Righthaven / Higbee & Associates**. Mass "IP address did X" lawsuits and settlement-extraction schemes; Prenda's founders were convicted of fraud. This mainly hits people downloading/seeding torrents or using piracy-addon Kodi builds/IPTV streams. **Defense is behavioural: don't download or distribute pirated media, don't host/seed torrents, don't link to pirate streams.**
- **Viral-video rights buyers — ViralHog, Jukin Media.** They acquire exclusive rights to videos that already spread online, rebuild/watermark them, then DMCA-takedown and invoice pages that embed or reuse the clip. **Don't embed or repost viral clips you didn't make or license**, even "credit the creator" is not a licence.
- **Trademark/brand enforcers — Nintendo, Disney, Toho, King, et al.** Cease-and-desists for fan games, emulators, ROMs, character art/merch, soundtracks, "-zilla" names, even "Candy"/"Saga" game titles. **Don't name products after someone else's mark or mascot**, don't use characters, logos, or soundtrack audio, don't host/emulate ROMs, don't sell fan art.
- **Font and software licence auditors — Monotype, Oracle, and similar.** They audit webfont usage, server installs, and Java/Oracle-licensed software, then demand true-ups. **Every font file and paid library must have a documented licence that covers web/app embedding and the traffic/seat count you're using.**
- **The common thread:** they profit from ambiguity and from assets that arrived in the repo without a recorded source or license. A repo that can show where every asset came from and under what license is a poor target; a site with a random Google-Images hero is a good one.

## Non-negotiable asset rules (the actual defense)

### Images, photos, video, audio

- **Never pull images from Google Images, Pinterest, a competitor's site, a news article, a Discord/Reddit post, or "wallpaper" sites.** Finding it online is not a licence. This applies to hero images, blog thumbnails, OG/social images, email headers, README screenshots, deck slides, demo videos, and favicon/logo art.
- **Never ship stock images with watermarks**, and never remove/crop a watermark. A stock preview you didn't pay to license is the classic PicRights/Getty letter.
- **Demo videos must be recorded from the real product** (screen capture or real footage) — not stock footage, not someone else's product video, not licensed music. Provenance/credits as above.
- **Never reuse viral clips, memes, movie/TV stills, game captures, anime frames, album/single art, or soundtrack audio.** Not as a background video, not in a portfolio demo, not embedded from YouTube/TikTok/Twitter — embedding is still public display. Credit is not permission.
- **Approved sources, in order of preference:** (1) assets you created yourself — **generate your own images with an AI tool you have a commercial licence for, or make your own SVG/CSS illustrations/charts/screenshots** — no third-party copyright to clear; (2) own photography/illustrations/commissioned work with a written licence/assignment covering commercial + web use; (3) public-domain / CC0 (e.g. Unsplash/Pexels licences — check they permit commercial use and don't imply endorsement; NASA/ESA/public-domain government sources with attribution terms respected); (4) purchased stock with the invoice saved and the licence covering web/ads/unlimited or high-enough impressions; (5) CC-BY with the exact attribution the licence requires, on a visible credits page. **When a real photo would be a random web find or an unlicensed stock shot, generate the illustration instead — it's the cheapest way to have zero copyright exposure.**
- **Record provenance for every file.** An `assets/CREDITS.md` (or the site's existing credits page data — e.g. PG-Website's Media Credits page) lists: file path, source URL, author, licence name + version, licence URL, date obtained, invoice/receipt reference for paid assets, and any modifications. If a file has no provenance entry, it doesn't ship.
- **Keep the originals and receipts.** Save the stock invoice/licence PDF and DMCA/CC licence text with the asset; it's your first response to a demand letter.
- **Templates / UI kits / component libraries (e.g. MotionSites.ai templates, Aceternity, Magic UI, Codrops demos):** the template's code, prompts, and demo assets are someone's IP. Check the licence/plan before shipping any of it (paid/unlimited vs free-with-attribution), record template URL + licence + date in the project notes/credits, don't reuse their demo stock photos/copy/logos/fonts, and don't copy a paid template verbatim. Adapt the structure/motion to your own palette, copy, and licensed assets.
- **AI-generated images:** use a tool whose terms allow commercial use, keep the prompt/record, and **don't prompt copyrighted characters, franchises, logos, living artists' styles by name, or "in the style of <studio>"**, and don't reference specific stock photos to imitate. Don't generate photorealistic images that look like a specific real person or that you'd present as a real customer/employee/testimonial (fake reviews and fake people are banned — `design/avoiding-ai-ui-slop.md`). Generated images can still reproduce protected expression — review before shipping (`ai/llm-features.md`). For UI/illustration work prefer **generated or hand-built SVG/diagram/brand-style graphics** over stock photos; note the tool + prompt in the provenance entry (`CREDITS.md` line: "generated with <tool>, <date>, no third-party assets").
- **Don't hotlink images** from third-party servers (publisher CDNs, stock hosts, other sites) — it's both a licensing use and a privacy/reliability dependency. Download into the repo only when licensed.
- **Screenshots of other products** (for comparisons, "works with X", reviews): limited, necessary, no claims of affiliation, and don't use them as your hero art or imply endorsement.

### Fonts

- **Use one of:** the system UI stack (no files to licence), an open-licensed webfont (SIL OFL like IBM Plex/JetBrains Mono/Public Sans, Apache, etc.) with its licence file committed, or a paid web licence that covers your domains/traffic.
- **Never copy font files from a design, download .ttf/.woff2 from a random site, or lift an unlicensed webfont from another site's CSS.** Monotype's audit model is finding a commercial font (Helvetica, Arial-adjacent clones, Proxima Nova, Futura, etc.) on a server with no licence.
- **Self-host OFL fonts** with the `OFL.txt` alongside; avoid hotlinking Google Fonts CDN if you want zero third-party logging (`privacy/README.md`), but the CDN itself isn't a troll risk — the licence file is what matters. CI (`configs/ci-policy-check.sh` check #9) fails on any `fonts.googleapis.com` or `fonts.gstatic.com` reference so fonts have to be self-hosted with the licence file.
- **Don't subset/convert a commercial font** to dodge detection; that's a stronger infringement case, not a defence.

### Code, content, names

- **No copy-pasted code from random blog posts/Stack Overflow without checking the licence** (Stack Overflow is CC BY-SA 4.0 — attribution/compatibility matters for proprietary code); use official docs' examples, packages with compatible licences (MIT/Apache/BSD), and record new dependencies (`security/supply-chain.md`).
- **No copyleft (GPL/AGPL) code or assets in proprietary products** unless the product is actually released under that licence — check the package licence list.
- **Product/brand names:** no third-party trademarks, no near-miss mascots, no "-zilla", no "Candy"/"Saga"/"Poké"/"Mario"/"Disney"-style names or logos; check USPTO/EUIPO/UKIPO and domain/social availability before committing to a name. Don't put "for [brand]" in a way that implies affiliation; use "works with" plain-text nominative references at most.
- **No fan games, ROM hacks, emulators (as a product), console ROM distribution, or character art/merch** using someone else's IP — these get C&Ds regardless of "non-commercial/fan".
- **Don't scrape and republish** other sites' content, reviews, routing data, job listings, or maps without licence; don't copy whole pages/paragraphs into your site ("spun" content is infringing too).
- **Music/audio:** licensed library with invoice, or royalty-free/CC0 with terms recorded; no commercial tracks (even 10 seconds) in demos, videos, or background; no YouTube Audio Library track used off-YouTube if its terms restrict that.
- **User-uploaded content:** if users can post images/files/reviews, run DMCA safe-harbor plumbing — registered DMCA agent (§512), designated contact on site, takedown/counter-notice process, repeat-infringer policy, and don't review-and-approve infringing content yourself (you can lose safe harbor). Don't launch UGC without this.

## If a demand letter, C&D, or DMCA notice arrives

1. **Don't panic-pay and don't ignore the deadline — route it to counsel and insurance first.** A demand letter is not a judgment; deadlines in them are often artificial.
2. **Preserve everything before changing anything:** keep the letter/envelope/email + headers, save the page URL + screenshots, the asset file, its provenance/credits entry, receipts, and site logs. Don't delete the file or page in a panic until evidence is saved (screenshots/hashes). After preserving, removing an infringing asset is generally sensible; keep the record.
3. **Verify the claim:** Is the asset actually still on the site? Does the letter identify the exact image/file and a valid registration? Is the claimant the owner or an agent? Is the use actually infringing, licensed, or fair use (critique, commentary, parody, news)? Is the demand amount proportional to the real licence fee and statutory damages risk?
4. **Reply only through counsel** (or the insurer's IP counsel); don't send a personal email confessing, arguing, or bargaining, and don't sign anything. A short "I'm seeking counsel, preserve all records" is usually enough once counsel agrees.
5. **DMCA counter-notice** is only for takedowns of content you're authorized to host; it exposes you to a copyright suit if wrong. Consult first. Never file a counter-notice on a stock-image claim without counsel.
6. **Copyright claims have a 3-year statute of limitations** in the US; old letters referencing older use may be weaker than they look — counsel can assess.
7. **Insurance and entity hygiene:** do business through the LLC (Patty G Technologies LLC), keep personal and business assets separate, consider cyber/E&O/media liability insurance for the product; never personally guarantee a licence or claim. Don't post about the claim publicly.
8. **Fix the root cause:** remove the asset or license it, add provenance/credits if missing, check the rest of the repo/site for similar unlicensed assets (the same crawler usually finds more than one), and add the CI asset check so it doesn't recur.

## Make the repo a hard target (CI + review)

- **Asset provenance check:** every binary image/video/audio/font in `public/`, `src/assets/`, `static/` must appear in `assets/CREDITS.md` (or the credits data file) with source + licence; CI fails otherwise. A `scripts/check-assets.*` + allowlist of self-made files (`public/screenshots/…`, logos, OG images generated from code) is cheap insurance.
- **No unlicensed font files:** allow only OFL/Apache system fonts or fonts with a committed licence file; CI can check `*.woff2`/`*.ttf` files against a font allowlist (`design/README.md`, `legal/ip-and-copyright-safety.md`).
- **No hotlinked remote images/fonts** in HTML/CSS (`url(https://...)` / `<img src="https://other-domain/...">`): flag in review or CI; all media self-hosted or from a licensed CDN you pay for.
- **No copyrighted characters/logos/music** in assets, filenames, or prompt fixtures; don't check in demo media from streaming/TV/games.
- **Name/trademark check** before a product name or logo ships (USPTO + domain + a quick web search for the mark); record the check date.
- **Credits page kept current:** public credits with attribution lines required by CC-BY/OFL/Unsplash; the page itself is evidence of good-faith compliance (and the law/design requirements in `../legal/README.md` and `design/README.md`).
- **Test the unlicensed-asset path:** a unit/CI test that fails when an image lacks a credits entry — same pattern as the policy-check script (`../configs/ci-policy-check.sh`).
- **Due diligence for media in generated/uploaded content:** if the app renders user content or AI output, don't let placeholder/demo data include real brands, stills, or music; strip any demo media from production bundles.

## Checklist

- [ ] Every image/video/audio/font is generated/self-made (preferred), commissioned with a licence, public-domain/CC0, or paid-for with invoice — never from a search engine, social post, or someone else's site. Prefer AI-generated or hand-built SVG/charts over sourcing real photos.
- [ ] No stock watermarks, no viral clips, no movie/TV/game stills, no commercial music, no character/fan art, no ROMs/emulators.
- [ ] `assets/CREDITS.md` (or credits page data) lists path, source URL, author, licence + URL, date, invoice ref; CI fails on unlisted assets.
- [ ] Fonts: OFL/Apache with licence file or paid web licence covering your sites; no copied font files; no unlicensed webfonts in CSS.
- [ ] Product/brand names checked against trademarks, no borrowed mascots/logos/"-zilla"/"Candy"/"Saga" naming, no implied brand affiliation.
- [ ] Code/OSS: licences compatible with a proprietary product; no GPL/AGPL in proprietary code; dependencies tracked.
- [ ] AI assets: commercially permitted tool, prompts/records kept, no protected characters/artist names/logos in prompts, no lookalike stock/real people.
- [ ] UGC (if any): registered DMCA agent, takedown/counter-notice process, repeat-infringer policy, safe-harbor not broken by approving content.
- [ ] Plain-language credits page live and current.
- [ ] Demand-letter playbook known: preserve evidence, verify claim/registration, route to counsel + insurer, don't pay/answer blindly, remove and fix root cause after preserving.
- [ ] LLC + insurance + records hygiene in place; no public comment on claims.
- [ ] CI asset/font/hotlink checks run; no demo/brand media in production bundles.
