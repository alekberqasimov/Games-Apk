# Decision log / conversation baseline
2026-12-14 — owner approved starting project and preserving discussion in GitHub. This is a comprehensive project decision summary, not a verbatim private chat export.
D01: Monthly/yearly budget, savings goals with month/year/date, contributions journal, accounts, transaction journal, analytics, calendar, recurring payments. Single integrated finance app; Android APK for owner testing and AAB for Play.
D02: Three languages AZ, EN, RU; language selector; system-language default proposed in prior discussion, AZ fallback for unsupported locale, user can override. AZN base default; multicurrency separated by currency until explicit conversion.
D03: Custom categories/subcategories, icons/colors/order/limits, add/edit/archive/delete/reassign; custom typed fields, required/optional, default values, reorder and category scope. Preserve historical values when archived.
D04: Google Play purchases should be offered as expenses with user's permission; optional local notification access, explicit confirmation by default; opt-in per-source auto-add only for unambiguous events. Google Play Billing is not a cross-app transaction history API. No SMS, accessibility scraping, bank login, or broad email access. Bank/Wallet adapters are candidates pending device tests; manual import always available.
D05: Deduplication, reversals/refunds, audit log, editable suggestions, rules, subscription reminders and recurring expense schedule; no claim of universal detection.
D06: Gamification as optional non-monetary achievements, no gambling or cash rewards. Premium finance visual style with light/dark themes; sample dashboard, savings progress, budget thresholds 75/90/100%, charts, calendar. Prior assistant proposed both premium and gamified design; blend as provisional default.
D07: AdMob reserved placements on overview/analytics/goals; optional journal placement subject to UX review; voluntary rewarded ads only for nonessential cosmetic extras; no launch/interstitial/paywall interruption in V1.0. No real ads in development, no financial data in ad requests, UMP consent independent of notification consent. Owner account not needed yet.
D08: Offline-first, no registration, local backup/restore, export CSV, PIN/biometric lock; Excel/PDF, debt/calculators, widgets, family/cloud later. No actual financial transfers or regulated advice.
D09: Play compliance mandatory release gate; no guaranteed approval. API 36, AAB, signing, 16 KB support, declarations, privacy policy, ads, target audience, store listing, device tests, applicable closed testing and review.
D10: GitHub games/finpocket; preserve working versions; source, docs, QA, status, changelog, APK and ZIP verified separately. Owner asked to record discussion so future chats continue without drift.
Open: final brand/package availability, support email, developer site/domain, Play account type/date, AdMob production IDs, signing key custody, target market, notification source coverage. No credentials requested.

D11 (2026-12-14): Owner requires comprehensive malware/hacker protection. Security by design, OWASP MASVS/MASTG, defense in depth, secure supply chain and signed releases are mandatory. Proposed encrypted Room integration with SQLCipher subject to compatibility/security review, no custom crypto; independent security review before production. No absolute guarantee on compromised OS.

D12: Owner requires APK delivery after every successful release for testing on their phone. Separate test package com.finpocket.budget.test from production package. Prototype stores preferences only; no real financial entries until encrypted ledger and privacy controls are implemented. A fresh CI debug signature may require uninstalling previous test app; persistent test key to be arranged before real test-data migrations.

D13 (2026-12-14): owner reports safety/license warning on installing v0.1.0. Exact cause unconfirmed. Pause direct debug distribution; use verified non-debug release and Play Internal Testing as preferred path. Owner-controlled signing key required; no credentials in chat. Retain prior test artifacts with warning. No fake license or security bypass.

D14: Owner approved continuing development/testing while installation warning and signing remain unresolved. Synthetic in-memory demonstration only; no bypass and no new direct APK distribution until applicable signing/warning gate passes.

D15: Owner requests direct GitHub APK download links in the current chat whenever a test release is needed. Use verified, versioned, commit-pinned artifacts, include ZIP and checksums; do not misrepresent build links as downloads. Continue the existing roadmap and retain security gates.

D16: After CI-R1 success, split FP-002C into A (typed fields, in-memory audit, account management) and B (encrypted Room integration and device validation) to avoid enabling persistent sensitive data before dependency/security verification. Existing direct APK delivery gate remains unchanged.

D17: Owner explicitly requests fast phone testing with a downloadable APK like 0.1.0 before further changes. Allow a one-off synthetic development artifact with a temporary non-debuggable test signing certificate, isolated test package, CI verification and explicit warning disclosure. No production/public release, no security bypass, no sensitive data. This does not close FP-SEC-002 or replace persistent signing. Do not instruct installation if Play Protect blocks as harmful.

D18: Owner dislikes current prototype and requests continued implementation. Documentation baseline complete enough for development; keep it current rather than treating all documents as final. Prioritize cohesive usable UI and actual working APKs; UX redesign defaults provisional pending owner test. No production data or security shortcuts.

D19: 0.2.3 signed synthetic preview verified and delivered. Continue with isolated encrypted storage spike before UI integration; no automatic destructive recovery, no real data, no signed data-bearing preview until tested and persistent signing resolved.

D20: Owner wants each continuation and what comes next explained against the approved documentation. Add a complete 24-FR traceability matrix and provisional roadmap sub-batches; prioritize actual code after existing storage CI gate, not redundant documents.

D21 (2026-12-14): Owner approved larger six functional delivery packages. Consolidate work/reporting, preserve individual FR/NFR/SEC acceptance evidence and original FP identifiers. Do not skip failed gates or invent completion percentages. Package 1 remains open until tested persistent planning and linked wallet reconciliation; signed distribution gates remain separate.

D22: provisional linked-goal policy: reserve wallet per linked goal, zero initial amount, explicit internal transfer (no expense), same currency and sufficient recorded balance, append-only links, no direct reserve mutation or archive with remaining balance. Existing standalone plans retained. No conversion of historical allocations or external bank transfer; user can opt for standalone. Linked reserve counts toward synthetic 30-wallet cap. Revisit after actual user testing.

D23 provisional calendar semantics: Monday-start weeks, explicit exclusive-end report windows, monthly/yearly schedule anchored to original day, DST gaps advance by gap and overlaps choose earlier offset. Forecast includes known unposted eligible schedules and actual entries separately, not statistical prediction. Stable schedule/date identity; manual confirmation and durable occurrence/duplicate review required before posting. No automatic bank actions. Window and sandbox caps retained; revisit on 100k-entry performance testing.
