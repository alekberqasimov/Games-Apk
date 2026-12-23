# FP-004 / Package 3 — Detailed Software Requirements Specification
Version 0.1 | 2026-12-15 | proposed detailed baseline, not implemented or accepted
Owner direction: resume functional documentation; freeze further visual redesign at FP-UX5-B.
Parent: PRD v0.1, FR-008/011/012/022/023/024, NFR-004/005/006/007/010/012/013/014/018/019, SEC-01/04/06/07/08/10/16/20.
Existing ledger, goal and schedule behavior is the authority. Never replace it with notification-derived balances. All amounts integer minor units with explicit currency. This specification is a proposed implementation design under already approved broad feature scope; thresholds, schemas, supported bank profiles and auto-add gate remain subject to review.

## 1. Objective and boundary
Reduce manual expense-entry friction by optionally recognizing transaction-like notifications from explicitly selected installed sources. A notification is an untrusted suggestion, not proof of settlement or bank account ownership. No bank login, account API, SMS access, accessibility service, screen scraping, OTP collection, remote parser, or sending financial records to any third party. Manual journal remains complete without permissions, Internet or source support. No reading historical notifications on enable, no inference of a complete external subscription list, no external subscription cancellation or payment. No advertising interaction in this package.

## 2. Roles and user journeys
Single local owner; Android controls access grant; source apps are untrusted input. There is no remote administrator. Owner can enable, deny, pause, select sources, review candidates, create and disable rules, manage manually defined subscriptions, revoke and clear pending candidates. Consent is never bundled with onboarding, basic ledger functions or advertising.
Flow A: settings -> feature disclosure -> affirmative consent -> Android notification-access settings -> return -> inspect actual grant -> select supported source -> enable capture -> pending inbox -> review amount, date, currency, direction, wallet/category and possible duplicate -> confirm -> atomic journal link -> report.
Flow B: no grant, unsupported format, disconnected listener, locked key or disabled feature -> show status and manual entry; do not create a transaction.
Flow C: manual subscription -> recurrence/amount/currency/account/category/start/time zone/end/trial -> planned calendar -> review occurrence -> record or link/skip -> mark occurrence resolved. Cancelling a plan only affects FinPocket, not external merchant.
Flow D: explicit rule -> dry run with synthetic or minimized local candidates -> show rule effects -> enable suggestion mode -> review -> disable any time. Auto-add is a separate later activation gate.

## 3. Detailed functional requirements
Each numbered item inherits its parent FR. Acceptance IDs map to FP-004 acceptance matrix. All implementation and device tests NOT RUN.

| Detail ID | Parent | Requirement | Acceptance |
|---|---|---|---|
| FP4-001 | FR-008/024 | Capture defaults OFF for new and upgraded installs; no automatic permission prompt. | A01 |
| FP4-002 | FR-008/024 | In-app disclosure before consent and system access flow; describe cross-app access scope, local filtering, minimal retention, no sharing, optional nature and revocation. | A01,A02 |
| FP4-003 | FR-024 | Affirmative consent record version, time and status; back/dismiss/denial not consent. Material scope change requires new consent. | A02 |
| FP4-004 | FR-024 | Distinguish application consent, OS access, listener connection and source eligibility; show actual effective state. | A03 |
| FP4-005 | FR-008 | Select only explicitly supported installed source package/profile; no default blanket capture, source removal immediately disables new ingestion. | A04 |
| FP4-006 | FR-008/024 | Process new eligible notifications only after connection and active grant; do not enumerate historical active notifications as initial capture. | A03,A05 |
| FP4-007 | FR-008 | Source-specific versioned parser, bounded input, deterministic extraction of amount/currency/direction/date and minimized merchant if needed; no general interpretation of arbitrary messages. | A06,A07 |
| FP4-008 | FR-008 | Ignore unsupported sources, verification messages, OTP, PIN, account/card numbers and private message content; raw notification text must never persist or reach logs. | A04,A06,A08 |
| FP4-009 | FR-008/023 | Normalize validated positive minor units, currency, timestamp/time zone; conflicting amount/FX/direction or missing required fields yields no automatic posting. | A07,A09 |
| FP4-010 | FR-008 | Pending inbox displays only minimized fields, source label, reason for review and status; newest first; search/filter without exporting raw payload. | A10 |
| FP4-011 | FR-008 | Review editable fields, choose eligible account/category and required custom fields; no transfer destination inference. | A10,A11 |
| FP4-012 | FR-008/022 | Confirm creates exactly one ordinary journal entry through existing validation and audit boundary, using stable candidate-derived link. Atomic transaction. | A11,A12 |
| FP4-013 | FR-008 | Reject removes candidate's sensitive normalized fields; keep bounded keyed dedup tombstone only; cannot change money. | A13 |
| FP4-014 | FR-023 | Exact delivery idempotency on repeated callbacks/restart, scoped by source/profile and event identity; distinguish update of same notification from new payment. | A12,A14 |
| FP4-015 | FR-023 | Semantic duplicate comparison with existing manual/scheduled/automated records; amount and currency equality alone insufficient. | A15 |
| FP4-016 | FR-023 | Ambiguous match remains review-only. Offer explicit link to an eligible existing entry or record separate after confirmation; no silent deletion or merge. | A15,A16 |
| FP4-017 | FR-022/023 | Confirm/link/reject state transitions serialized with unique constraints and optimistic version check; stale UI reload, never retry monetary writes blindly. | A12,A16,A17 |
| FP4-018 | FR-008/022 | Corrections/refunds distinct from expenses; first implementation manual review only; no automatic reverse/delete of historical journal entries. | A18 |
| FP4-019 | FR-012 | Create rules with explicit source, direction, optional normalized merchant, currency and amount range; action suggests eligible wallet/category. | A19 |
| FP4-020 | FR-012 | Rule priority deterministic; same-priority conflicting targets require review; no arbitrary winner or silent fallback. | A20 |
| FP4-021 | FR-012 | Rule editor supports preview on synthetic/minimized local samples, edit, disable, delete and version history; no retroactive modification of accepted records. | A19,A21 |
| FP4-022 | FR-012 | Auto-add disabled initially, feature gate OFF in first release; separate explicit consent and safety acceptance before enabling. | A22 |
| FP4-023 | FR-012/023 | Proposed auto-add prerequisites: exact eligible parser, unambiguous rules and duplicate result, valid account/category/custom fields, current consent/grant, unlocked store. Any failure -> review or ignore. | A22 |
| FP4-024 | FR-022 | Audit records source type, candidate link, rule ID/version when applicable, event/decision times and user action; never full notification. | A23 |
| FP4-025 | FR-011 | Create/edit/pause local subscription plan with name, amount/currency, cadence, start, next date, optional trial/end, time zone, account/category and reminder preferences. | A24 |
| FP4-026 | FR-011/006 | Use existing scheduled payment recurrence and occurrence identity; no second financial posting engine. | A24,A25 |
| FP4-027 | FR-011 | Trial end, price change, next renewal reminders in app; proposed OS notifications separately opt-in, generic text by default. No guaranteed exact delivery. | A26 |
| FP4-028 | FR-011 | Changing amount/cadence affects future effective plan versions only; historical resolutions immutable; if unsupported, require pause and new plan rather than mutate history. | A27 |
| FP4-029 | FR-011/023 | Detected recurring expense may suggest a subscription only after review; no automatic claim of contract or subscription creation. | A28 |
| FP4-030 | FR-011 | Pausing or marking ended disables future local previews/reminders; clear explanatory message that external service is unchanged. | A27,A29 |
| FP4-031 | FR-024 | Revocation/disable immediately closes ingestion gate and invalidates queued generation tokens; purge unconfirmed candidate data on explicit clear, offer Android settings to revoke access. | A30,A31 |
| FP4-032 | FR-024/022 | Revocation does not silently erase user-confirmed journal records; separate deletion workflow with explanation and audit. | A30 |
| FP4-033 | FR-008/024 | No capture while encrypted DB unavailable, key invalidated, migration failed or application locked under future Package 4 policy; drop transient data without plaintext fallback. | A32 |
| FP4-034 | FR-008 | Bounded queue and storage, visible unavailable/overflow state and manual fallback; no endless retries or unbounded background work. | A33 |
| FP4-035 | FR-019/024 | All states, disclosure and error texts localized AZ/RU/EN; accessibility semantics, clear decline and manual paths. | A34 |
| FP4-036 | FR-022/024 | Test/diagnostic events contain counters and non-sensitive error codes only; no amounts/merchant/payload in logs or telemetry. | A08,A35 |

## 4. Proposed decisions and constraints
Initial supported-source profiles: none until synthetic fixtures and actual owner-authorized device tests establish source-specific grammar. No assumptions about individual bank app notification formats. Maintain profile allowlist with exact package and versioned grammar; do not use broad device app inventory permission. Source identity is a filter, not financial authenticity.
Initial candidate cap 500, input cap 4096 characters, processing queue 32, pending retention 30 days and dedup tombstone retention 90 days are proposed conservative limits, not policy mandates. Overflow discards new suggestions with non-sensitive counter, never posted records. Revisit against 100k-row NFR; current ledger cap remains an existing limitation. For expired tombstones or unavailable identity, route ambiguous events to review. Merchant hints optional, normalized and bounded; do not persist card/account numbers. No raw notification recovery; unsupported event can always be entered manually.
Matching proposed time window +/- 48h on same currency, amount, direction and eligible account with merchant evidence when available; a match is only a candidate. Manual wallet/timezone ambiguity remains review. Never deduplicate refund and original expense. Do not infer exact timestamp from locale ambiguity.
MVP: review-only, local reminders; OS reminder integration is separately gated. Auto-add is specified but locked OFF until consent, reversibility, security and false-positive acceptance reviewed. No new runtime permission in this documentation batch.

## 5. Nonfunctional and failure behavior
Avoid expensive work on notification callback thread; bounded local worker and cancellation tokens. Never persist raw content in work requests, saved state, crash reports, preferences, or logs. Database and commit failures roll back the decision and linked entry; pending state remains retriable after explicit reload. On device reboot/process death derive effective state from persisted consent plus current OS access, not cached permission. No historical backfill. Do not request grant repeatedly after decline. Distinguish status: off, awaiting system access, no eligible source, disconnected, ready, paused, storage unavailable. Always leave manual path.
Use text and non-color cues for all statuses. Accessibility 48dp target, large fonts, locale-aware input formatting; no UI visual design is approved by this spec. Encrypted storage and backup schema proposals require Package 4 review. Future app lock must also guard capture while locked.

## 6. Delivery stages
P3-A pure Kotlin normalized candidate/parser and rule contracts; synthetic fixtures only, no permission. P3-B encrypted candidate/inbox schema and atomic command boundary, additive migration from exact Room v5. P3-C Android opt-in listener and review UI functional flow, revoke/race/failure tests. P3-D subscription lifecycle, plan versioning and reminders without duplicate accounting. P3-E full QA/security/privacy, auto-add decision gate and physical device evidence. Only then accept Package 3. Package 4 documentation may proceed independently but its implementation must account for capture revocation, lock and backup exclusions. Visual FP-UX5-C deferred.

## 7. External references (checked 2026-12-15; verify again before release)
- Android NotificationListenerService API: https://developer.android.com/reference/android/service/notification/NotificationListenerService — connection lifecycle, restrictions and binding.
- Google Play User Data policy: https://support.google.com/googleplay/android-developer/answer/10144311 — sensitive data and prominent disclosure/affirmative consent.
- Existing project SEC-01..20 and release gate remain binding. No claim of Google Play approval.
