# Full implementation execution register — 2026-12-15
Canonical working register, created from the original detailed SRS and RTM at 7049f04e8aaef22275ccf25ccba5a820f8a08a2a. All 212 unique detail IDs and 211 unique planned acceptance IDs reconciled by ID and test link. No acceptance status is inherited from an aggregate CI result. This is the full work inventory, not a claim that 212 individual code audits are complete. Each row starts REVIEW REQUIRED (existing implementation may be complete, partial or absent); conditional rows remain conditional. Update individual rows after source inspection and exact evidence, not merely after implementing a related feature. Original SRS controls and open decisions remain authoritative; batch assignments are scheduling choices and cross-package dependencies remain.

## Execution rule
For each detail: inspect exact code and state/permission/storage boundaries; record IMPLEMENTED/PARTIAL/MISSING/BLOCKED/CONDITIONAL with source path and exact SHA; map the planned test ID to executable/manual acceptance, record PASS/FAIL/NOT RUN, artifact and environment. Complete only if the original acceptance criteria are met and exact evidence is available. DEV-08 owns the cross-package reconciliation and must not convert planned tests into PASS by inference. Production release requires DEV-09 independent gate. Continue independent packages while waiting for owner fixtures or decisions; do not silently remove scope. Codex prohibited unless explicit owner permission; use direct GitHub connector and normal trusted CI. No new tool permission, signing, data access or commercial approval implied.

## Baseline evidence (not detail-level acceptance)
- v0.3.23 exact source 7049f04e8aaef22275ccf25ccba5a820f8a08a2a: quick CI 49598983501 success, 124 JVM tests (0 failure/error/skip). 4KB release 49598983480/job152736697582 success and Android XML 42/42. 16KB job152736697082 partial XML 6 tests, 1 failure in NotificationProbeUiTest, instrumentation process crashed; no failure stack in XML or AndroidRuntime log. No inferred root cause. Production blocked.
- v0.3.22 release 49595733440: 4096 connected 41 tests finished, R8 smoke ANR dialog on first launch; 16384 UTP Maven HTTP429 before tests. Preserve evidence; do not bypass or auto-retry actual failure.
- Current APK is temporary debug synthetic-only; physical installation, security independent review, stable signer, privacy, release decisions and Play acceptance separate.

## Full requirement inventory

### DEV-01 (30 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FP4-001 | FR-008/024 | Capture defaults OFF for new and upgraded installs; no automatic permission prompt. | A01 | REVIEW REQUIRED; NOT RUN |
| FP4-002 | FR-008/024 | In-app disclosure before consent and system access flow; describe cross-app access scope, local filtering, minimal retention, no sharing, optional nature and revocation. | A01,A02 | REVIEW REQUIRED; NOT RUN |
| FP4-003 | FR-024 | Affirmative consent record version, time and status; back/dismiss/denial not consent. Material scope change requires new consent. | A02 | REVIEW REQUIRED; NOT RUN |
| FP4-004 | FR-024 | Distinguish application consent, OS access, listener connection and source eligibility; show actual effective state. | A03 | REVIEW REQUIRED; NOT RUN |
| FP4-005 | FR-008 | Select only explicitly supported installed source package/profile; no default blanket capture, source removal immediately disables new ingestion. | A04 | REVIEW REQUIRED; NOT RUN |
| FP4-006 | FR-008/024 | Process new eligible notifications only after connection and active grant; do not enumerate historical active notifications as initial capture. | A03,A05 | REVIEW REQUIRED; NOT RUN |
| FP4-007 | FR-008 | Source-specific versioned parser, bounded input, deterministic extraction of amount/currency/direction/date and minimized merchant if needed; no general interpretation of arbitrary messages. | A06,A07 | REVIEW REQUIRED; NOT RUN |
| FP4-008 | FR-008 | Ignore unsupported sources, verification messages, OTP, PIN, account/card numbers and private message content; raw notification text must never persist or reach logs. | A04,A06,A08 | REVIEW REQUIRED; NOT RUN |
| FP4-009 | FR-008/023 | Normalize validated positive minor units, currency, timestamp/time zone; conflicting amount/FX/direction or missing required fields yields no automatic posting. | A07,A09 | REVIEW REQUIRED; NOT RUN |
| FP4-010 | FR-008 | Pending inbox displays only minimized fields, source label, reason for review and status; newest first; search/filter without exporting raw payload. | A10 | REVIEW REQUIRED; NOT RUN |
| FP4-011 | FR-008 | Review editable fields, choose eligible account/category and required custom fields; no transfer destination inference. | A10,A11 | REVIEW REQUIRED; NOT RUN |
| FP4-012 | FR-008/022 | Confirm creates exactly one ordinary journal entry through existing validation and audit boundary, using stable candidate-derived link. Atomic transaction. | A11,A12 | REVIEW REQUIRED; NOT RUN |
| FP4-013 | FR-008 | Reject removes candidate's sensitive normalized fields; keep bounded keyed dedup tombstone only; cannot change money. | A13 | REVIEW REQUIRED; NOT RUN |
| FP4-014 | FR-023 | Exact delivery idempotency on repeated callbacks/restart, scoped by source/profile and event identity; distinguish update of same notification from new payment. | A12,A14 | REVIEW REQUIRED; NOT RUN |
| FP4-015 | FR-023 | Semantic duplicate comparison with existing manual/scheduled/automated records; amount and currency equality alone insufficient. | A15 | REVIEW REQUIRED; NOT RUN |
| FP4-016 | FR-023 | Ambiguous match remains review-only. Offer explicit link to an eligible existing entry or record separate after confirmation; no silent deletion or merge. | A15,A16 | REVIEW REQUIRED; NOT RUN |
| FP4-017 | FR-022/023 | Confirm/link/reject state transitions serialized with unique constraints and optimistic version check; stale UI reload, never retry monetary writes blindly. | A12,A16,A17 | REVIEW REQUIRED; NOT RUN |
| FP4-018 | FR-008/022 | Corrections/refunds distinct from expenses; first implementation manual review only; no automatic reverse/delete of historical journal entries. | A18 | REVIEW REQUIRED; NOT RUN |
| FP4-019 | FR-012 | Create rules with explicit source, direction, optional normalized merchant, currency and amount range; action suggests eligible wallet/category. | A19 | REVIEW REQUIRED; NOT RUN |
| FP4-020 | FR-012 | Rule priority deterministic; same-priority conflicting targets require review; no arbitrary winner or silent fallback. | A20 | REVIEW REQUIRED; NOT RUN |
| FP4-021 | FR-012 | Rule editor supports preview on synthetic/minimized local samples, edit, disable, delete and version history; no retroactive modification of accepted records. | A19,A21 | REVIEW REQUIRED; NOT RUN |
| FP4-022 | FR-012 | Auto-add disabled initially, feature gate OFF in first release; separate explicit consent and safety acceptance before enabling. | A22 | REVIEW REQUIRED; NOT RUN |
| FP4-023 | FR-012/023 | Proposed auto-add prerequisites: exact eligible parser, unambiguous rules and duplicate result, valid account/category/custom fields, current consent/grant, unlocked store. Any failure -> review or ignore. | A22 | REVIEW REQUIRED; NOT RUN |
| FP4-024 | FR-022 | Audit records source type, candidate link, rule ID/version when applicable, event/decision times and user action; never full notification. | A23 | REVIEW REQUIRED; NOT RUN |
| FP4-031 | FR-024 | Revocation/disable immediately closes ingestion gate and invalidates queued generation tokens; purge unconfirmed candidate data on explicit clear, offer Android settings to revoke access. | A30,A31 | REVIEW REQUIRED; NOT RUN |
| FP4-032 | FR-024/022 | Revocation does not silently erase user-confirmed journal records; separate deletion workflow with explanation and audit. | A30 | REVIEW REQUIRED; NOT RUN |
| FP4-033 | FR-008/024 | No capture while encrypted DB unavailable, key invalidated, migration failed or application locked under future Package 4 policy; drop transient data without plaintext fallback. | A32 | REVIEW REQUIRED; NOT RUN |
| FP4-034 | FR-008 | Bounded queue and storage, visible unavailable/overflow state and manual fallback; no endless retries or unbounded background work. | A33 | REVIEW REQUIRED; NOT RUN |
| FP4-035 | FR-019/024 | All states, disclosure and error texts localized AZ/RU/EN; accessibility semantics, clear decline and manual paths. | A34 | REVIEW REQUIRED; NOT RUN |
| FP4-036 | FR-022/024 | Test/diagnostic events contain counters and non-sensitive error codes only; no amounts/merchant/payload in logs or telemetry. | A08,A35 | REVIEW REQUIRED; NOT RUN |

### DEV-02 (17 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FPC-016 | FR-002 | Define monthly/yearly limits by currency and optional category; exclude transfers and separate actual from forecast. | C016 | REVIEW REQUIRED; NOT RUN |
| FPC-017 | FR-002/006 | Copy/rollover semantics and category hierarchy aggregation require explicit policy; proposed alerts 75/90/100% only once per approved threshold event. | C017 | REVIEW REQUIRED; NOT RUN |
| FPC-018 | FR-003 | Create goals with target amount/currency/date/priority/status; show remaining and required contribution. | C018 | REVIEW REQUIRED; NOT RUN |
| FPC-019 | FR-003/013 | Use existing linked reserve/account and audited movements for contributions/withdrawals; no double expense. | C019 | REVIEW REQUIRED; NOT RUN |
| FPC-020 | FR-003/022 | Pause, complete, cancel and correct goals with explicit disposition of linked reserve; no automatic loss. | C020 | REVIEW REQUIRED; NOT RUN |
| FPC-021 | FR-005 | Daily/weekly/monthly/yearly and custom period actuals by currency, category and account; half-open intervals. | C021 | REVIEW REQUIRED; NOT RUN |
| FPC-022 | FR-005/006 | Forecast limited to known unresolved planned amounts plus current records; disclose no predictive balance guarantee. | C022 | REVIEW REQUIRED; NOT RUN |
| FPC-023 | FR-006 | Schedule recurrence with due date, explicit local zone, amount, eligible category/account; show upcoming/overdue occurrences. | C023 | REVIEW REQUIRED; NOT RUN |
| FPC-024 | FR-006/023 | Review/confirm or explicitly link/skip occurrence via existing ledger transaction and stable identity. | C024 | REVIEW REQUIRED; NOT RUN |
| FPC-025 | FR-006/022 | Future schedule revision and correction preserve historical occurrence decisions; pause/new plan until versioning approved. | C025 | REVIEW REQUIRED; NOT RUN |
| FPC-026 | FR-006/024 | In-app reminders and separately optional OS reminders; generic text default, permission denial safe; no payment execution. | C026 | REVIEW REQUIRED; NOT RUN |
| FP4-025 | FR-011 | Create/edit/pause local subscription plan with name, amount/currency, cadence, start, next date, optional trial/end, time zone, account/category and reminder preferences. | A24 | REVIEW REQUIRED; NOT RUN |
| FP4-026 | FR-011/006 | Use existing scheduled payment recurrence and occurrence identity; no second financial posting engine. | A24,A25 | REVIEW REQUIRED; NOT RUN |
| FP4-027 | FR-011 | Trial end, price change, next renewal reminders in app; proposed OS notifications separately opt-in, generic text by default. No guaranteed exact delivery. | A26 | REVIEW REQUIRED; NOT RUN |
| FP4-028 | FR-011 | Changing amount/cadence affects future effective plan versions only; historical resolutions immutable; if unsupported, require pause and new plan rather than mutate history. | A27 | REVIEW REQUIRED; NOT RUN |
| FP4-029 | FR-011/023 | Detected recurring expense may suggest a subscription only after review; no automatic claim of contract or subscription creation. | A28 | REVIEW REQUIRED; NOT RUN |
| FP4-030 | FR-011 | Pausing or marking ended disables future local previews/reminders; clear explanatory message that external service is unchanged. | A27,A29 | REVIEW REQUIRED; NOT RUN |

### DEV-03 (33 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FPC-031 | FR-016/007 | On storage/key/migration failure show recoverable error; do not recreate database or expose stale sensitive state. | C031 | REVIEW REQUIRED; NOT RUN |
| FP5-001 | FR-016 | App lock optional by explicit setup; no silent downgrade after enablement. | T01 | REVIEW REQUIRED; NOT RUN |
| FP5-002 | FR-016 | Create/confirm PIN using salted slow verifier, no plaintext storage/logging; proposed minimum six digits. | T02 | REVIEW REQUIRED; NOT RUN |
| FP5-003 | FR-016 | Change PIN, disable lock or add authenticator only after fresh configured authorization. | T03 | REVIEW REQUIRED; NOT RUN |
| FP5-004 | FR-016 | Use system BiometricPrompt, strong biometric when supported; no biometric template collection. | T04 | REVIEW REQUIRED; NOT RUN |
| FP5-005 | FR-016 | Check authenticator combinations by OS; explicit configured PIN fallback, no fabricated success. | T05 | REVIEW REQUIRED; NOT RUN |
| FP5-006 | FR-016 | Biometric cancel, timeout, lockout or enrollment change keeps lock active. | T06 | REVIEW REQUIRED; NOT RUN |
| FP5-007 | FR-016 | Durable bounded PIN attempt throttling; monotonic elapsed time and conservative reboot recovery; no auto-wipe. | T07 | REVIEW REQUIRED; NOT RUN |
| FP5-008 | FR-016 | Lock on process start and configured inactivity/background interval; mask sensitive content immediately on background. | T08 | REVIEW REQUIRED; NOT RUN |
| FP5-009 | FR-016 | No unlocked session or finance snapshot in Bundle, saved state, preferences or notification. | T09 | REVIEW REQUIRED; NOT RUN |
| FP5-010 | FR-016/024 | Central session gate for sensitive reads/writes and file operations; stale callbacks rejected. | T10 | REVIEW REQUIRED; NOT RUN |
| FP5-011 | FR-016/008 | When locked, suspend capture and discard transient inputs; no replay on unlock. | T11 | REVIEW REQUIRED; NOT RUN |
| FP5-012 | FR-016 | Lock/revoke invalidates jobs and staged outputs; commit boundary serializes generation check. | T12 | REVIEW REQUIRED; NOT RUN |
| FP5-013 | FR-016 | Forgot PIN: configured recovery authenticator only, or explicitly destructive reset and separate backup. | T13 | REVIEW REQUIRED; NOT RUN |
| FP5-014 | FR-016 | Key loss or DB/envelope inconsistency fails closed; no silent regeneration. | T14 | REVIEW REQUIRED; NOT RUN |
| FP5-015 | FR-015 | Backup only upon explicit request and fresh authorization when lock enabled; no automatic upload by app. | T15 | REVIEW REQUIRED; NOT RUN |
| FP5-016 | FR-015 | Independent backup passphrase, not PIN or DB key; confirmation and no password reset promise. | T16 | REVIEW REQUIRED; NOT RUN |
| FP5-017 | FR-015 | Reviewed password KDF and authenticated encryption, versioned bounded parameters, fresh salts/nonces, authenticated metadata. | T17 | REVIEW REQUIRED; NOT RUN |
| FP5-018 | FR-015 | Coherent logical snapshot at one revision, stable IDs, schema and record counts; no live SQLite/WAL copy. | T18 | REVIEW REQUIRED; NOT RUN |
| FP5-019 | FR-015 | Backup ledger, accounts, categories, fields, audit, goals, plans; optional appearance/receipts. | T19 | REVIEW REQUIRED; NOT RUN |
| FP5-020 | FR-015/024 | Exclude device keys, PIN, raw/pending capture, grant/consent activation, dedup secrets; rules only disabled if included. | T20 | REVIEW REQUIRED; NOT RUN |
| FP5-021 | FR-015 | Use system document picker and encrypted output only; no shared plaintext temporary backup. | T21 | REVIEW REQUIRED; NOT RUN |
| FP5-022 | FR-015 | Report verified export only after successful authenticated readback; provider partial writes disclosed. | T22 | REVIEW REQUIRED; NOT RUN |
| FP5-023 | FR-015 | Authenticate entire archive and validate supported schema before active mutation. | T23 | REVIEW REQUIRED; NOT RUN |
| FP5-024 | FR-015 | Preview date range, currencies, counts and scope; explicit replace-only default, no silent merge. | T24 | REVIEW REQUIRED; NOT RUN |
| FP5-025 | FR-015 | Private encrypted staging validates all references, historical links, arithmetic and required attachments. | T25 | REVIEW REQUIRED; NOT RUN |
| FP5-026 | FR-015 | Crash-safe generation activation; old or new complete state only, never mixed. | T26 | REVIEW REQUIRED; NOT RUN |
| FP5-027 | FR-015 | Cross-device restore generates fresh local keys, excludes device sessions and auth material. | T27 | REVIEW REQUIRED; NOT RUN |
| FP5-028 | FR-015/016 | Restore leaves capture/auto-add/OS reminder activation off; destination lock policy retained or set up. | T28 | REVIEW REQUIRED; NOT RUN |
| FP5-038 | FR-016 | Privacy screen explains local data, auth, consent, backup, export and external copies. | T38 | REVIEW REQUIRED; NOT RUN |
| FP5-039 | FR-016/024 | Reset explicit scope and irreversible warning, fresh auth if available; separate destructive recovery flow. | T39 | REVIEW REQUIRED; NOT RUN |
| FP5-040 | FR-016/024 | Durable reset marker before deletion; close capture, invalidate jobs, delete DB/WAL/staged files/keys/attachments/prefs/cache. | T40 | REVIEW REQUIRED; NOT RUN |
| FP5-041 | FR-016 | After reset no automatic import/restore or stale worker resurrection; external copies unaffected. | T41 | REVIEW REQUIRED; NOT RUN |

### DEV-04 (23 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FPC-003 | FR-013 | Create, rename, archive/delete only where safe, select explicit supported currency and show balance. | C003 | REVIEW REQUIRED; NOT RUN |
| FPC-004 | FR-013/004 | Represent opening balance through an explicitly classified audited operation; define inclusion in reports before implementation. | C004 | REVIEW REQUIRED; NOT RUN |
| FPC-005 | FR-004/013 | Record income and expense with positive minor-unit amount, wallet, category, date and applicable required custom fields. | C005 | REVIEW REQUIRED; NOT RUN |
| FPC-006 | FR-004/013 | Same-currency internal transfers debit/credit two distinct eligible accounts atomically; no expense or income. | C006 | REVIEW REQUIRED; NOT RUN |
| FPC-007 | FR-004/013 | Cross-currency transfer remains proposed separate scope until explicit actual debit/credit amounts, fee and rounding policy approved. | C007 | REVIEW REQUIRED; NOT RUN |
| FPC-008 | FR-004/022 | Edit/delete and correction must respect schedule/goal/import links, preserve audit and reject invalid transitions. | C008 | REVIEW REQUIRED; NOT RUN |
| FPC-009 | FR-004/022 | Refund/reversal references original when available; partial and repeated refund caps and accounting classification require decision. | C009 | REVIEW REQUIRED; NOT RUN |
| FPC-010 | FR-004 | Search/filter by date, currency, wallet, kind, category and permitted note/field; deterministic sorting and paging. | C010 | REVIEW REQUIRED; NOT RUN |
| FPC-011 | FR-009 | Create/edit/archive income/expense categories and parent links; validate same kind, cycles and usage. | C011 | REVIEW REQUIRED; NOT RUN |
| FPC-012 | FR-009/004 | Reassign and delete only with explicit impact preview, valid target and atomic update of dependent records/links. | C012 | REVIEW REQUIRED; NOT RUN |
| FPC-013 | FR-009/007 | Choose icon at creation or edit; stable appearance keys and persistence, optional color/order future scope. | C013 | REVIEW REQUIRED; NOT RUN |
| FPC-014 | FR-010 | Category-specific custom field definitions, required flag and supported types; validate values at commit. | C014 | REVIEW REQUIRED; NOT RUN |
| FPC-015 | FR-010 | Additional multi-select, amount/date-time, rating, URL/notes and attachment types require separate typed contract and migration. | C015 | REVIEW REQUIRED; NOT RUN |
| FPC-028 | FR-007/013 | Current zero-balance cash/card AZN and USD wallet defaults documented; no synthetic transactions; owner must decide empty vs starter wallets. | C028 | REVIEW REQUIRED; NOT RUN |
| FP5-029 | FR-014 | CSV export explicit scope and plaintext warning; audit/raw notification excluded by default. | T29 | REVIEW REQUIRED; NOT RUN |
| FP5-030 | FR-014 | Versioned UTF-8 columns, ISO dates, explicit currency, minor units; spreadsheet text neutralization. | T30 | REVIEW REQUIRED; NOT RUN |
| FP5-031 | FR-014 | CSV picked URI only, bounded parse, MIME/name untrusted; never execute formulas. | T31 | REVIEW REQUIRED; NOT RUN |
| FP5-032 | FR-014 | Preview mapping, delimiter/locale confirmation, row errors and eligible wallet/category. | T32 | REVIEW REQUIRED; NOT RUN |
| FP5-033 | FR-014/023 | Stable batch and row identity; exact repeats idempotent, similar amount review-only. | T33 | REVIEW REQUIRED; NOT RUN |
| FP5-034 | FR-014 | Validate selected rows and atomically commit bounded batch through existing journal rules. | T34 | REVIEW REQUIRED; NOT RUN |
| FP5-035 | FR-014/022 | Record import batch and entry provenance; audited correction respects later edits and links. | T35 | REVIEW REQUIRED; NOT RUN |
| FP5-036 | FR-010/014 | Receipt import uses selected URI, allowlisted formats, sniffing and bounds, generated encrypted filename. | T36 | REVIEW REQUIRED; NOT RUN |
| FP5-037 | FR-010/014 | Explicit receipt link/delete, no dangling attachment, no automatic OCR or upload. | T37 | REVIEW REQUIRED; NOT RUN |

### DEV-05 (13 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FPC-029 | FR-004/022 | Preserve immutable change history, identity and source links; expose understandable timeline without raw notification or secrets. | C029 | REVIEW REQUIRED; NOT RUN |
| FPC-030 | FR-004/005/013 | Replace whole-ledger snapshots and fixed caps only through approved paging/index/migration plan; never silently truncate history. | C030 | REVIEW REQUIRED; NOT RUN |
| FP6-036 | NFR-001/002/003/004/007/010/013/014/016/017 | Cold startup target <=2 seconds to usable correct first screen on approved midrange physical device; separate locked, unlocked and recovery cases. | Q036 | REVIEW REQUIRED; NOT RUN |
| FP6-037 | NFR-001/002/003/004/007/010/013/014/016/017 | Maintain crash-free session target >=99.9% only with defined session denominator and adequate sample; distinguish from Android vitals daily-user metrics. | Q037 | REVIEW REQUIRED; NOT RUN |
| FP6-038 | NFR-001/002/003/004/007/010/013/014/016/017 | Preferred universal APK <=30 MB, measure exact signed bytes; AAB and installed size separately reported. | Q038 | REVIEW REQUIRED; NOT RUN |
| FP6-039 | NFR-001/002/003/004/007/010/013/014/016/017 | Core stays offline; no startup dependency on consent, ads, billing or external services. CPU/network failure cannot block journal. | Q039 | REVIEW REQUIRED; NOT RUN |
| FP6-040 | NFR-001/002/003/004/007/010/013/014/016/017 | Support 100k journal rows target via indexed queries, paging/lazy rendering and bounded in-memory snapshots. Existing 500 entry/2000 audit bounds require explicit migration/refactor, not just cap removal. | Q040 | REVIEW REQUIRED; NOT RUN |
| FP6-041 | NFR-001/002/003/004/007/010/013/014/016/017 | Proposed p95 initial journal page <=500ms, indexed filter <=700ms, committed entry <=500ms, dashboard period aggregation <=1s on agreed reference device; measure complete flow. | Q041 | REVIEW REQUIRED; NOT RUN |
| FP6-042 | NFR-001/002/003/004/007/010/013/014/016/017 | Animations finite and cancellable; no permanent GPU effects, redundant background recomposition or unnecessary wake locks. | Q042 | REVIEW REQUIRED; NOT RUN |
| FP6-043 | NFR-001/002/003/004/007/010/013/014/016/017 | Bound large lists, image decoding, queues and caches; no unbounded memory growth; preserve records under low memory/storage. | Q043 | REVIEW REQUIRED; NOT RUN |
| FP6-044 | NFR-001/002/003/004/007/010/013/014/016/017 | Proposed p95 slow-frame rate <=5% per agreed scroll/transition workload; report frame-time distribution and refresh rate separately; no frame metric hides data correctness. | Q044 | REVIEW REQUIRED; NOT RUN |
| FP6-045 | NFR-001/002/003/004/007/010/013/014/016/017 | Do not relax SQLCipher encryption, transaction/audit invariants, idempotency or input validation to hit performance metrics. | Q045 | REVIEW REQUIRED; NOT RUN |
| FP6-046 | NFR-001/002/003/004/007/010/013/014/016/017 | Profile 16KB runtime and native library alignment separately on supported devices/emulator; test API26 compatibility and R8 release behavior. | Q046 | REVIEW REQUIRED; NOT RUN |

### DEV-06 (35 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FP6-001 | FR-017/019 | Achievements optional, local, disableable; no mandatory streak or engagement prompt. | Q001 | REVIEW REQUIRED; NOT RUN |
| FP6-002 | FR-017/019 | Versioned deterministic achievement definitions, evaluated from committed records only; no reward for spending volume, transactions created solely for rewards or financial outcomes. | Q002 | REVIEW REQUIRED; NOT RUN |
| FP6-003 | FR-017/019 | Examples: first valid journal record, first budget configured, review completed, first goal created. No cash, redeemable assets or randomized rewards. | Q003 | REVIEW REQUIRED; NOT RUN |
| FP6-004 | FR-017/019 | Define calendar-day streak by recorded review actions in selected local time zone, not expense count; clock/timezone ambiguity does not punish or manipulate user. | Q004 | REVIEW REQUIRED; NOT RUN |
| FP6-005 | FR-017/019 | Use stable milestone ID and occurrence key; repeated evaluation, restart and import do not multiply awards. | Q005 | REVIEW REQUIRED; NOT RUN |
| FP6-006 | FR-017/019 | Allow user to hide or clear achievement history separately from ledger; no mutation of monetary data. | Q006 | REVIEW REQUIRED; NOT RUN |
| FP6-007 | FR-017/019 | Distinguish earned history from current goal/budget status after edit/delete; no misleading claim of financial success. | Q007 | REVIEW REQUIRED; NOT RUN |
| FP6-008 | FR-017/019 | Optional local celebration follows reduced-motion setting and OS animation preferences; skip while locked or during sensitive work. | Q008 | REVIEW REQUIRED; NOT RUN |
| FP6-009 | FR-017/019 | No notifications pressuring user to spend, maintain streaks or view ads. Any engagement reminder is separate opt-in, generic and rate-limited. | Q009 | REVIEW REQUIRED; NOT RUN |
| FP6-010 | FR-018/016/024 | Advertising feature OFF until approved provider setup, audience/privacy review and separate release gate. No SDK or network in core ledger. | Q010 | REVIEW REQUIRED; NOT RUN |
| FP6-011 | FR-018/016/024 | Consent lifecycle uses approved UMP integration; refresh consent info per eligible launch, present required form and expose privacy options when required. | Q011 | REVIEW REQUIRED; NOT RUN |
| FP6-012 | FR-018/016/024 | No ad request before canRequestAds and all stricter app gates are satisfied; unknown/error/offline state suppresses ads. | Q012 | REVIEW REQUIRED; NOT RUN |
| FP6-013 | FR-018/016/024 | Deduplicate SDK initialization and ad requests across callbacks, rotation and recomposition. | Q013 | REVIEW REQUIRED; NOT RUN |
| FP6-014 | FR-018/016/024 | Privacy options change invalidates ad generation, removes visible ad and prevents stale callback display or new loads until policy rechecked. | Q014 | REVIEW REQUIRED; NOT RUN |
| FP6-015 | FR-018/016/024 | Independent capture, backup, analytics and ad consent; one grant never implies another. | Q015 | REVIEW REQUIRED; NOT RUN |
| FP6-016 | FR-018/016/024 | Only allowlisted non-sensitive placement ID, size and lifecycle signals cross ad adapter; no amounts, merchant, account/category labels, receipts, raw messages, user-derived segments or identifiers from ledger. | Q016 | REVIEW REQUIRED; NOT RUN |
| FP6-017 | FR-018/016/024 | Review SDK automatic collection, merged manifest, dependencies, network endpoints and privacy declarations before enabling; no unsupported zero-collection claim. | Q017 | REVIEW REQUIRED; NOT RUN |
| FP6-018 | FR-018/016/024 | Development variants use official demo IDs/test mode only, never live ad clicks or production credentials. No mediation in initial proposal. | Q018 | REVIEW REQUIRED; NOT RUN |
| FP6-019 | FR-018/016/024 | Banner only in separately approved non-sensitive surface with dedicated reserved space, away from navigation/confirm actions; no overlay or misleading labels. | Q019 | REVIEW REQUIRED; NOT RUN |
| FP6-020 | FR-018/016/024 | No ads in onboarding, lock/recovery, permission/consent, entry edit, capture review, payment confirmation, backup/restore/import/export/reset or receipt display. | Q020 | REVIEW REQUIRED; NOT RUN |
| FP6-021 | FR-018/016/024 | No interstitial, app-open, forced rewarded, exit ads or ads blocking ledger access. | Q021 | REVIEW REQUIRED; NOT RUN |
| FP6-022 | FR-018/016/024 | No-fill, timeout, network loss or SDK error collapses ad slot safely without covering controls or blocking rendering; bounded retries, lifecycle cancellation. | Q022 | REVIEW REQUIRED; NOT RUN |
| FP6-023 | FR-018/016/024 | Proposed rewarded cosmetic extras only; prior clear disclosure of action and exact reward, explicit affirmative opt-in and skip; no monetary, transferable or random reward. | Q023 | REVIEW REQUIRED; NOT RUN |
| FP6-024 | FR-018/016/024 | Reward grant idempotent per completed eligible callback; never reward click, not-completed or stale session; no financial balance change. | Q024 | REVIEW REQUIRED; NOT RUN |
| FP6-025 | FR-018/016/024 | No hidden ad refresh loops, click incentives or background impressions; respect SDK placement policy; proposed daily rewarded limit three pending approval. | Q025 | REVIEW REQUIRED; NOT RUN |
| FP6-026 | FR-018/016/024 | Ad adapter disabled during lock, reset and restore; reset clears local optional reward state per approved policy, never resets external provider records by false claim. | Q026 | REVIEW REQUIRED; NOT RUN |
| FP6-027 | FR-018/016/024 | Store disclosures include actual SDK processing, privacy options and ads; age/audience and regional applicability reviewed before launch. | Q027 | REVIEW REQUIRED; NOT RUN |
| FP6-028 | PROPOSED-NEW | Free tier retains complete basic ledger, budgets/goals, manual workflows and safety functions; no paywall for reading/exporting/deleting one's existing records, security or recovery. | Q028 | CONDITIONAL; NOT RUN |
| FP6-029 | PROPOSED-NEW | Proposed Premium benefits: ad-free experience and optional additional cosmetic packs/advanced report presentation only after owner approves feature matrix. | Q029 | CONDITIONAL; NOT RUN |
| FP6-030 | PROPOSED-NEW | No Premium implementation until separate approval of pricing, one-time vs subscription model, regions, taxes, trial/renewal/refund and entitlement architecture; financial assumptions not revenue forecasts. | Q030 | CONDITIONAL; NOT RUN |
| FP6-031 | PROPOSED-NEW | If approved, use applicable Google Play billing for digital features unless documented permitted alternative applies; platform localized product/price and terms, no hardcoded currency quote. | Q031 | CONDITIONAL; NOT RUN |
| FP6-032 | PROPOSED-NEW | No entitlement from pending/failed purchase; verified grant only, acknowledge within applicable Play window; idempotent purchase state. | Q032 | CONDITIONAL; NOT RUN |
| FP6-033 | PROPOSED-NEW | Define verification and restore across devices/accounts, expiry/refund/revoke and bounded offline policy; any backend requires separate privacy/security design and approval. | Q033 | CONDITIONAL; NOT RUN |
| FP6-034 | PROPOSED-NEW | FinPocket paid subscription entitlement is distinct from user's personal subscription tracker; no automatic ledger charge creation. | Q034 | CONDITIONAL; NOT RUN |
| FP6-035 | PROPOSED-NEW | No aggressive upsell, dark patterns, fake scarcity or forced conversion. Clear terms and subscription management path when applicable. | Q035 | CONDITIONAL; NOT RUN |

### DEV-07 (14 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FPC-001 | FR-001 | Show selected-currency balance, actual income, expenses, net and recent entries; separate planned from actual. | C001 | REVIEW REQUIRED; NOT RUN |
| FPC-002 | FR-001/007 | Four workflow layouts retain all core routes and independent appearance settings. | C002 | REVIEW REQUIRED; NOT RUN |
| FPC-027 | FR-007/019 | Locale AZ/RU/EN, theme, workflow layout, skin and motion independent of monetary data; persisted on restart. | C027 | REVIEW REQUIRED; NOT RUN |
| FPC-032 | FR-019 | Every critical action has explicit validation, empty/loading/error/locked/offline states and accessible Save/Cancel; no visual artwork commitment. | C032 | REVIEW REQUIRED; NOT RUN |
| FP5-042 | FR-019 | AZ/RU/EN, accessible semantics, 48dp controls, large text and clear errors throughout. | T42 | REVIEW REQUIRED; NOT RUN |
| FP6-047 | FR-007/019; NFR-006/008/009 | All visible user-facing text AZ/RU/EN; locale-specific formatting without changing stored integer amounts, IDs or date semantics. | Q047 | REVIEW REQUIRED; NOT RUN |
| FP6-048 | FR-007/019; NFR-006/008/009 | Actionable target at least 48dp, meaningful semantics, accessible focus order, selection/error state and non-color cues. | Q048 | REVIEW REQUIRED; NOT RUN |
| FP6-049 | FR-007/019; NFR-006/008/009 | Support font scaling to 200%, narrow phones, tablets, rotation, keyboard and edge-to-edge insets without clipped critical controls. | Q049 | REVIEW REQUIRED; NOT RUN |
| FP6-050 | FR-007/019; NFR-006/008/009 | Use approved contrast target WCAG 2.2 AA as design benchmark (4.5:1 normal text, 3:1 large text and relevant UI graphics subject to applicability). | Q050 | REVIEW REQUIRED; NOT RUN |
| FP6-051 | FR-007/019; NFR-006/008/009 | Charts include textual amounts, period, currency, category and accessible summary; not solely color/animation; no misleading mixed currencies. | Q051 | REVIEW REQUIRED; NOT RUN |
| FP6-052 | FR-007/019; NFR-006/008/009 | All four existing navigation modes retain equivalent functional reach; visual skins independent of behavior and data. | Q052 | REVIEW REQUIRED; NOT RUN |
| FP6-053 | FR-007/019; NFR-006/008/009 | Reduced motion can disable decorative transitions and honor applicable OS animator scale; no flashing/mandatory animation or delayed action. | Q053 | REVIEW REQUIRED; NOT RUN |
| FP6-054 | FR-007/019; NFR-006/008/009 | Consistent empty/loading/error/permission-denied/offline/locked states; retain unsaved draft only within approved privacy policy; no silent data loss. | Q054 | REVIEW REQUIRED; NOT RUN |
| FP6-055 | FR-007/019; NFR-006/008/009 | Visual design remains deferred; document interaction contracts and reusable component semantics, not final artwork, palette or 3D asset choices. | Q055 | REVIEW REQUIRED; NOT RUN |

### DEV-09 (47 detail rows)
| Detail ID | Parent | Original requirement | Planned acceptance | Code / evidence state |
|---|---|---|---|---|
| FP9-001 | NFR-017/018/019; SEC-13/14/18 | Freeze exact source SHA, approved scope, dependency inventory, versionCode and target/min SDK before release candidate creation. | R001 | REVIEW REQUIRED; NOT RUN |
| FP9-002 | NFR-017/018/019; SEC-13/14/18 | Separate development, owner-signed UAT, Play internal/closed test and production channels; debug .devtest never promoted or submitted. | R002 | REVIEW REQUIRED; NOT RUN |
| FP9-003 | NFR-017/018/019; SEC-13/14/18 | Protect release branch and signing environment; maker/checker approval by authorized owner and reviewer, no untrusted PR access to release secrets. | R003 | REVIEW REQUIRED; NOT RUN |
| FP9-004 | NFR-017/018/019; SEC-13/14/18 | Preserve immutable artifacts with hashes, signer fingerprint, SBOM, test reports and provenance; do not overwrite versioned published files. | R004 | REVIEW REQUIRED; NOT RUN |
| FP9-005 | NFR-017/018/019; SEC-13/14/18 | Compile signed production AAB, validate manifest and bundle, and verify generated Play distribution APKs separately from upload certificate. | R005 | REVIEW REQUIRED; NOT RUN |
| FP9-006 | NFR-017/018/019; SEC-13/14/18 | Check APK CRC, signature, payload and ZIP byte parity before private approved direct delivery; no debug artifact described as production. | R006 | REVIEW REQUIRED; NOT RUN |
| FP9-007 | NFR-017/018/019; SEC-13/14/18 | Record each gate PASS/FAIL/NOT RUN/N/A with rationale, evidence ID, build and reviewer. No mandatory gate waived by compile success. | R007 | REVIEW REQUIRED; NOT RUN |
| FP9-008 | NFR-017/018/019; SEC-13/14/18 | VersionCode monotonically increases within distribution package; upgrade preserves records and schema, no destructive fallback. | R008 | REVIEW REQUIRED; NOT RUN |
| FP9-009 | NFR-017/018/019; SEC-13/14/18 | Propose rollout approval and monitoring thresholds separately from release creation; initial launch uses testing tracks first, staged rollout only for updates where eligible. | R009 | REVIEW REQUIRED; NOT RUN |
| FP9-010 | NFR-017/018/019; SEC-13/14/18 | Document halt/forward-fix procedure; halt does not downgrade installed clients. Never promise rollback of migrated data or weaker build. | R010 | REVIEW REQUIRED; NOT RUN |
| FP9-011 | SEC-01..20; NFR-005/015/016/018/019 | Map each SEC control to applicable MASVS category and versioned MASTG tests; record applicability and evidence. No certification claim. | R011 | REVIEW REQUIRED; NOT RUN |
| FP9-012 | SEC-01..20; NFR-005/015/016/018/019 | Inspect DB/WAL, files, caches, attachments, preferences and backups for plaintext or secret leaks; include device transfer behavior. | R012 | REVIEW REQUIRED; NOT RUN |
| FP9-013 | SEC-01..20; NFR-005/015/016/018/019 | Verify app lock, crypto/key lifecycle, invalidation, failure recovery and authenticated backup under Package 4. | R013 | REVIEW REQUIRED; NOT RUN |
| FP9-014 | SEC-01..20; NFR-005/015/016/018/019 | Inspect merged manifests, exported components, permissions, listener binding and document URI grants for every release variant. | R014 | REVIEW REQUIRED; NOT RUN |
| FP9-015 | SEC-01..20; NFR-005/015/016/018/019 | Verify actual network traffic and SDK collection across consent/deny/revoke/offline, TLS and ad-disabled conditions. | R015 | REVIEW REQUIRED; NOT RUN |
| FP9-016 | SEC-01..20; NFR-005/015/016/018/019 | Run malformed input, overflow, parser, duplicate and malicious import/receipt cases; verify bounded resource use. | R016 | REVIEW REQUIRED; NOT RUN |
| FP9-017 | SEC-01..20; NFR-005/015/016/018/019 | Generate exact-build dependency SBOM, license report, SCA and secret scan; review vulnerabilities and fix or record permitted lower-risk exception. | R017 | REVIEW REQUIRED; NOT RUN |
| FP9-018 | SEC-01..20; NFR-005/015/016/018/019 | Review CI pinning, Gradle verification metadata, trusted runners, artifact integrity and signing secret isolation. | R018 | REVIEW REQUIRED; NOT RUN |
| FP9-019 | SEC-01..20; NFR-005/015/016/018/019 | Test release R8/minification, non-debuggable flags, 4KB/16KB runtime, native alignment, API support and physical devices. | R019 | REVIEW REQUIRED; NOT RUN |
| FP9-020 | SEC-01..20; NFR-005/015/016/018/019 | Independent authorized mobile security assessment before sensitive production release; separate assessor findings from developer self-tests. | R020 | REVIEW REQUIRED; NOT RUN |
| FP9-021 | SEC-01..20; NFR-005/015/016/018/019 | Maintain finding register severity, exploitability, exposure, affected version, owner, fix deadline and residual decision. | R021 | REVIEW REQUIRED; NOT RUN |
| FP9-022 | SEC-01..20; NFR-005/015/016/018/019 | Re-run impacted and regression tests after remediation on exact candidate; stale evidence cannot approve new build. | R022 | REVIEW REQUIRED; NOT RUN |
| FP9-023 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Verify current Google Play target API rule at submission; as of 2026-12-15 mobile new/update API36+ since 2026-08-31. | R023 | REVIEW REQUIRED; NOT RUN |
| FP9-024 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Verify 16KB compatibility requirement and test native SQLCipher in runtime environment; record no exemption assumed. | R024 | REVIEW REQUIRED; NOT RUN |
| FP9-025 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Owner confirms developer account type, verification, contacts, jurisdictions and track eligibility; no account status inferred. | R025 | REVIEW REQUIRED; NOT RUN |
| FP9-026 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | If personal developer account created after 2023-11-13, confirm applicable 12 testers opted in continuously for 14 days before applying for production; verify actual Console status. | R026 | REVIEW REQUIRED; NOT RUN |
| FP9-027 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Use Play App Signing, separate upload key and distribution signer; protected owner secrets and certificate fingerprints; document key-loss process. | R027 | REVIEW REQUIRED; NOT RUN |
| FP9-028 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Prepare privacy policy URL and in-app notice matching actual build, controller/contact, data purpose, retention, security, rights/deletion and third parties. | R028 | REVIEW REQUIRED; NOT RUN |
| FP9-029 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Complete Data Safety declaration for applicable tracks based on actual off-device transmission, including SDKs; internal-only exemption checked separately. | R029 | REVIEW REQUIRED; NOT RUN |
| FP9-030 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Complete Financial Features declaration for applicable tracks; personal budgeting is not bank/payment execution; assess Other or relevant category from actual functions. | R030 | REVIEW REQUIRED; NOT RUN |
| FP9-031 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Review notification access, prominent disclosure, consent, source filtering and revocation under User Data policy before enabling capture. | R031 | REVIEW REQUIRED; NOT RUN |
| FP9-032 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Complete App Content: ads, audience, content rating, app access instructions, privacy/deletion and applicable declarations; do not fabricate rating or account deletion link. | R032 | REVIEW REQUIRED; NOT RUN |
| FP9-033 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Store listing AZ/RU/EN describes implemented functions only, no guaranteed savings/security/approval, no unreleased screenshots presented as live features. | R033 | REVIEW REQUIRED; NOT RUN |
| FP9-034 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Review ad/billing policies only if enabled; test credentials and optional Premium remain unapproved, no hidden purchases. | R034 | REVIEW REQUIRED; NOT RUN |
| FP9-035 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Verify trademark/name, third-party license notices, asset provenance and applicable consumer/privacy/tax obligations with qualified owner/legal review. | R035 | REVIEW REQUIRED; NOT RUN |
| FP9-036 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Perform internal install via Play and applicable closed test, pre-launch report, feedback fixes and production-access approval before launch. | R036 | REVIEW REQUIRED; NOT RUN |
| FP9-037 | FR-008/014/015/016/018/024; SEC-04/06/08/10/11/14/18 | Triage FP-SEC-002 installer warning with exact screen/device/version/hash; harmful verdict blocks affected distribution; never disable protection. | R037 | REVIEW REQUIRED; NOT RUN |
| FP9-038 | SEC-17/18/20; NFR-002/010/019 | Maintain incident register with timestamp, severity, affected versions, scope, status, evidence, owner and next action; no real ledger or secrets in public repo. | R038 | REVIEW REQUIRED; NOT RUN |
| FP9-039 | SEC-17/18/20; NFR-002/010/019 | Provide owner-approved security contact and responsible disclosure instructions; never request raw finance data, PIN or backup password. | R039 | REVIEW REQUIRED; NOT RUN |
| FP9-040 | SEC-17/18/20; NFR-002/010/019 | Classify suspected data leakage, ledger corruption, signing compromise or harmful-app verdict as urgent; halt affected release/distribution while triaged. | R040 | REVIEW REQUIRED; NOT RUN |
| FP9-041 | SEC-17/18/20; NFR-002/010/019 | Preserve evidence in restricted location; minimize data and document chain of custody; do not copy actual customer data to public GitHub. | R041 | REVIEW REQUIRED; NOT RUN |
| FP9-042 | SEC-17/18/20; NFR-002/010/019 | Contain via supported Play halt/unpublish options and future compatible fix; no remote wipe or silent telemetry; offline app cannot assume remote feature kill. | R042 | REVIEW REQUIRED; NOT RUN |
| FP9-043 | SEC-17/18/20; NFR-002/010/019 | Perform root cause analysis and corrective/preventive actions with owner, deadline and effectiveness test. | R043 | REVIEW REQUIRED; NOT RUN |
| FP9-044 | SEC-17/18/20; NFR-002/010/019 | Assess notification obligations with applicable law/qualified counsel; owner approves accurate user communications and update guidance. | R044 | REVIEW REQUIRED; NOT RUN |
| FP9-045 | SEC-17/18/20; NFR-002/010/019 | Verify recovery of encrypted ledger, keys and backups before reopening release; user records remain accessible under approved safe recovery. | R045 | REVIEW REQUIRED; NOT RUN |
| FP9-046 | SEC-17/18/20; NFR-002/010/019 | Monitor aggregate Play vitals, support reports, consent issues, data loss and installation failures; no financial telemetry. Define denominators and thresholds. | R046 | REVIEW REQUIRED; NOT RUN |
| FP9-047 | SEC-17/18/20; NFR-002/010/019 | Schedule dependency/policy review and maintenance with explicit ownership; update risk register and release documentation on changes. | R047 | REVIEW REQUIRED; NOT RUN |

### Source index
- [docs/FP-002_003_CORE_SRS.md](docs/FP-002_003_CORE_SRS.md)
- [docs/FP-004_SRS.md](docs/FP-004_SRS.md)
- [docs/FP-005_SRS.md](docs/FP-005_SRS.md)
- [docs/FP-006_SRS.md](docs/FP-006_SRS.md)
- [docs/FP-009_010_SRS.md](docs/FP-009_010_SRS.md)


## 2026-12-23 • Smart Receipt 0.4.0–0.5.0
[Ordered implementation and acceptance register](SMART_RECEIPT.md) • SR-00 OPEN, SR-01..06 WAIT. Owner requests sequential closure. FR-001/004/005/006/011/013/022/023/024, SEC-01/07/14/15/16/18/20. Earlier run 49626595084 failed 16 KB instrumentation. Revalidate 0.3.25-rc1 before feature work. Documentation only, no runtime or APK claim.


### SR-00 / DEV-05-A • 2026-12-23
One-session owner authorization for FinPocket only. 9a54d63 fixed CalendarIndexRegressionTest. Run 51200616869 exposed same missing custom values in ScheduleStorageTest:211. Supply empty map for synthetic entry, retain encryption, audit and amount checks. Add emulator R8 launch TotalTime, analytics accessibility upper bound and swipe frame counters. No device performance claim. Pending full dual validation. FR-004/011, NFR-004/007/013/016/018, SEC-01/06/13/16/18/20. SR-01..06 waiting.


### FinPocket SR-01 0.4.0-rc1: offline camera and photo receipt review
SR-00 baseline 867cd8d passed run 51201678072, 43 instrumentation tests each. First 4096 system error dialog (cause unknown) then unchanged pass 158157677710, 16384 passed 158146050475. Cold ms 428/450/316 and 629/557/515, analytics accessibility upper bounds 2066/2194 ms, swipe 3/43 and 3/44 janky frames. No physical/production claim. SR-01 candidate: bundled OCR, bounded image and EXIF handling, contrast, no ledger mutation, editable temporary AZ/EN/RU review. Synthetic image test pending. Camera return under lock, cancellation, real low light, deskew, device acceptance remain open. FR-001/004, SEC-01/14/16/20. SR-02..06 waiting.


### FinPocket SR-01: correct tilted scans and discard active scans on screen lock
2d9b516 quick 51208428124 passed. Artifact 17611018355 matching SHA256, CRC, APK inside ZIP identical, v2 debug signer. Add edge projection skew correction within ±10°, bounded thumbnail, flat page fallback and tilted synthetic instrumented test. Screen off cancels recognition and purges preview. FR-004 SEC-01/14/16/20. Pending dual runtime, physical camera acceptance open.


### FinPocket SR-01: record dual Android results and device acceptance boundary
8c478c6ec7c5e4ae8dce0d691773987a9a1cefe3 | CI PASS 51209511944 API 35: 45 tests each 4096 (158180999116) and 16384 (158180998507), R8 smoke passed. Synthetic TOTAL 15.00 AZN, invalid file, tilted lines, flat page. Quick 51209512132 artifact 17611004702: v0.4.0-rc1-devtest code 34, debug v2, APK SHA256 39675b7ae79d6c90edf821687dd26273d8826ce089c1da1e281a57103ffa454e, ZIP 7bfe1c25af13bc59dfbf1e9d0aa376f430945987243b9d09483a1fd469b729a3, CRC and embedded APK match. FR-004 SEC-01/14/16/20. SR-01 OPEN for device camera/picker return, cancellation, locked session, real low-light AZ recognition. No raw receipts in GitHub. SR-02..06 WAIT per sequential owner rule. No production authorization.

### 0.4.1-rc1 · 35 · FR-008/023/024 · SEC-01/14/16/20
Owner requested opt-in notification review. Devtest session only, Birbank/ABB/Wallet, explicit selection and start, volatile 20 rows, clear on stop/revoke/lock, no journal posting. Synthetic parser and consent tests added, CI and physical acceptance pending. Cross-source deduplication, edits, durable signing and Play review open. No release approval. SR-01 remains open.

### 0.4.1-rc1 verification · FR-008/023/024 · SEC-01/14/16/20
Private synthetic devtest ec8a4fd2a117bbe40af260bf1eb14126025e5d34 run 51339021830 artifact 17665621654, 130 unit PASS; APK SHA256 cfb4edc8c335152ea05ad50628bbfc812b6d8998d06a77fe2527a2bd2a73bd5a, CRC, v2 signature and inner ZIP byte equality verified. Temporary signer differs from 0.4.0. Initial UI test expected obsolete disabled copy. Test-only 8715e176a7ff0c912ee4c79e8a6d859400432ecd checks disabled start and updated copy. CI 51342038046 passed 45 Android tests per API35 4096/16384 and R8 smoke. No actual bank notification, Play Protect or physical acceptance claim. Next: owner-signed distribution, controlled source acceptance, review/edit and cross-source dedup; SR-01 remains open.

### 0.4.2-rc1 · 36 · FR-004/008/024 · SEC-01/14/16/20
Owner reported Play Protect installation block. Same listener declaration in 0.4.0 and 0.4.1, specific verdict unconfirmed. Remove listener registration and source UI from quickTest. CI must reject listener in packaged manifest. Debug lab retained for isolated tests. OCR and local reminder permissions unchanged. Synthetic only, no Play approval. CI pending.

### 0.4.2-rc1 evidence · FR-004/008/024 · SEC-01/14/16/20
8c5633a2e96404ae1a5c378fb9ba03f6572d8095 quick 51348216989 artifact 17669577824: 130 unit tests passed, no listener in device APK, v2 temporary signer changed, CRC and inner APK match SHA256 9421937aefe09930ae04fa8408e2eafa7fca5c968ed847731e1dafac846395fa. Validation 51348217057 passed 4/16 KiB API 35. Private synthetic only. Physical installation, Play Protect outcome and owner signing pending.

### 0.4.3-rc1 · 37 · FR-001/004/024 · SEC-01/14/16/20
Owner-selected indigo and mint home. Keep persisted layout and skin choices. New home and center entry to ReceiptImport, goals in header, category chart. OCR remains text review only. No schema or notification changes. CI and device acceptance pending.

### 0.4.3-rc1 verification · FR-001/004/024 · SEC-01/14/16/20
bf88d9222bba28d48adb7d3dd0816e9ac47847ef quick 51388654567 artifact 17685449188: 130 JVM tests passed. v2 temporary signer changed. CRC, inner APK and SHA256 verified 589ceb35a908b989005b2964251b443d7f20082b2c27eeb75f94362190bd190a. Fixed localization heading and pinned goals. Validation 51388654577 API35 4096 passed, 16384 process crash AndroidAutofillManager.onSemanticsChanged in JIT during journal lifecycle, GMS also crashed. Unchanged retry passed. Track recurrence. Home and center receipt controls covered, no hardware camera, Play or production signing claims. SR-01 field check pending.
