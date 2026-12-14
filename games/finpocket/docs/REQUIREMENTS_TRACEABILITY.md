# Requirements traceability / roadmap acceptance
Date: 2026-12-14. Baseline FR/NFR v0.1, PRD, ROADMAP and current code.
Statuses: PREVIEW = synthetic UI/domain only; SOURCE = implementation not verified by complete required tests; PLANNED = not implemented; VERIFIED = acceptance evidence for full requirement. No full production requirement is marked VERIFIED at this checkpoint. 0.2.3 signed preview passed CI, phone UAT not recorded. 0.2.4 storage candidate validation run 49275311073 in progress at author inspection. Never equate CI packaging with runtime, security or release acceptance.

| FR | Milestone | Current scope / status | Remaining acceptance evidence |
|---|---|---|---|
| FR-001 | FP-002/003 | PREVIEW currency balances, monthly totals, recent activity | Persistent totals match journal, goals/budget summary, currency isolation, responsive screen |
| FR-002 | FP-003 | PLANNED | Monthly/yearly category budgets, copy/rollover, exact 75/90/100% thresholds, transfers excluded |
| FR-003 | FP-003 | PLANNED, basic SavingsMath only | Multiple goals, dates and periods, contribution/withdrawal ledger, pause/finish/archive, exact remaining and schedule |
| FR-004 | FP-002/003 | PREVIEW income/expense/transfer CRUD; SOURCE atomic storage | Persist, reopen, search/filter, refund/reversal, savings accounting, no duplicate/partial writes |
| FR-005 | FP-003 | PREVIEW monthly per-currency comparison | Daily/weekly/monthly/yearly filters, category breakdown, forecasts clearly labeled, reconciliation |
| FR-006 | FP-003 | PLANNED | Calendar, recurring reminders, timezone and idempotency, denied permission and scheduling |
| FR-007 | FP-001/005 | PREVIEW persisted locale/theme/onboarding | Currency preferences, privacy/lock settings, restart and locale migration |
| FR-008 | FP-004 | PLANNED | Explicit consent, allowed sources, review/edit/reject, manual fallback; real-source tests, no cross-app Billing history claim |
| FR-009 | FP-002 | PREVIEW category tree, rename/archive/delete unused | Persistent icons/colors/order/limits/reassignment and historical references |
| FR-010 | FP-002/005 | PREVIEW text, number, date, Boolean, single-select | Persist definitions/values/options; defaults/order; amount/time/multi-select/rating/URL/notes/receipt; archive and validation |
| FR-011 | FP-004 | PLANNED | Subscription recurrence, trial/renewal/price changes, local reminders |
| FR-012 | FP-004 | PLANNED | Rule conditions/actions, priority, consent, enable/disable, undo; deterministic evaluation |
| FR-013 | FP-002 | PREVIEW wallets, rename/delete unused, same-currency transfers; SOURCE storage | Opening balance, archive, persistent account names, exact currency balances and referential protection |
| FR-014 | FP-005 | PLANNED | CSV preview/import/export, duplicate and injection tests; user file picker, receipt import |
| FR-015 | FP-005 | PLANNED | Encrypted portable backup, wrong password/tamper rejection, atomic restore and recovery |
| FR-016 | FP-005 | PLANNED, baseline no backup/no network | PIN/biometric lock, rate limiting, background lock, deletion, consent revocation |
| FR-017 | FP-006 | PLANNED | Optional achievements/streaks, no monetary rewards or compulsory ads |
| FR-018 | FP-006 | PLANNED | UMP/test ads, no-fill/offline, consent and privacy, no finance payloads |
| FR-019 | FP-001/009 | PREVIEW AZ/EN/RU resources and selector | Full screen-by-screen localization, no ledger loss on locale change, large-font accessibility |
| FR-020 | Later | PLANNED | Separate debt-management requirements and accounting |
| FR-021 | Later | PLANNED | Calculator definitions, assumptions and formula tests |
| FR-022 | FP-002/004 | PREVIEW in-memory history; SOURCE atomic DB entry audit | Durable audit, field snapshots, source, undo/reversal, recovery and retention |
| FR-023 | FP-004 | PLANNED | Source idempotency, cross-source ambiguity review, duplicate/refund separation |
| FR-024 | FP-004/005 | PLANNED | Opt-in granular permission/source preferences, revoke and clear pending data |

## Next implementation sequence (provisional sub-batches, not dates)
- FP-002C-B1-R1: complete 0.2.4 compilation, KSP/Room schema export, release inspection, emulator instrumentation. Record actual pass/fail and evidence. Map NFR-005/010/013/015/016/018 and SEC-01/02/07/12/16/20.
- FP-002C-B2: persistent full data model for account/category names, typed field definitions/options/values, before/after audit; repository transactions and version-controlled schema migrations. Test invalid input, duplicate IDs, references, reopen, failed transaction rollback and historical preservation. FR-004/009/010/013/022.
- FP-002C-B3: connect repository to UI with asynchronous load/save/error states, no silent reset; persistent synthetic acceptance, rotation/locale/process restart; manual recovery flow, no real data until encryption/security/owner signing gates met. FR-001/004/007/013/019/022.
- FP-003A: implement budget month/year, category limits, actual expense aggregation, threshold signals, copy and rollover policy; reconcile transfers and refunds. FR-002/001/005.
- FP-003B: implement goals, target/date, initial saved amount, contribution periods, contribution/withdrawal history and progress; no double counting; FR-003/004/001.
- FP-003C: calendar, recurring schedules, period/category analytics, forecasts and reminder settings; FR-005/006. 
- FP-004: review inbox and source adapters, detection opt-in, dedup, subscriptions and rules; FR-008/011/012/023/024. No promise that every bank/app notification is parseable.
- FP-005: PIN/biometric, encrypted backup/restore, CSV and receipt import, delete/reset/privacy, FR-014/015/016; verify security before any real use.
- FP-006: achievements and consent-based test ads, FR-017/018.
- FP-009/010: full NFR/SEC, store requirements, UAT, owner-controlled signing, actual Google Play review. Later FR-020/021 separate.

## NFR cross-cutting gates
NFR-001/002/003 startup, stability, size measured on documented builds/devices, not estimated; NFR-004 offline core; NFR-005/010/018/019 security, migrations, release blockers; NFR-006/008/009 localization, accessibility, API26+/tablet/insets; NFR-007 100k records performance, current demo cap is not acceptance; NFR-011/012 ads consent and financial-data isolation; NFR-013 exact integer currency accounting; NFR-014 deterministic rules/idempotency; NFR-015 verified dependency inventory/license/SBOM/vulnerability review; NFR-016 ELF and APK alignment plus 16KB runtime test; NFR-017 artifact verification and durable signing. All full acceptance gates remain open. 
## Reporting
For each batch report code changes, FR/NFR/SEC IDs, source/CI/device evidence, APK delivery or exact blocker, remaining next sub-batch. Keep roadmap and traceability current; do not expand documentation at the expense of working code. No guessed percentages or date promises.

## R2 evidence update
Run 49275311073 compile/unit/lint/unsigned package/zipalign passed (22/22 unit tests; 19 lint warnings and 1 hint). Emulator failed before executing instrumentation because adb was missing from PATH. FR-004/013/022 and storage/security NFR gates still SOURCE, not VERIFIED. R2 repairs tooling and adds ELF 16 KiB static gate and atomic rollback test. FP-002C-B2 remains gated by runtime evidence.

## Migration preparation
NFR-010: archived byte-identical generated Room schema v1 and added five locally passing host SQLite contract tests (FR-004/009/013/022). These check structural integrity, not SQLCipher, Android runtime, key recovery, or a completed v1-to-v2 migration. FP-002C-B2 remains gated on R2 Android instrumentation.

## R3 evidence
NFR-016 static alignment verified for packaged 64-bit libraries in APK/AAB; runtime compatibility still open. FR-004/013/022, NFR-005/010/018 and SEC-20 remain SOURCE pending actual Android storage tests. R2 infrastructure failure diagnosed from downloaded emulator log (AVD not found). Shared R3 runner added; B2 remains isolated until acceptance.

## R4 build reliability
NFR-015/017: pinned official KSP implementation resolution and post-compile dependency cache save. Runtime gates unchanged; earlier static passes remain evidence only for their exact builds. New build pending.

Parallel preparation only: FP-003A-D1 branch finpocket/fp-003a-budget commit 6131cf4ce700f4b83707d479a85fb718a8708be3 contains budget math, local JVM 5/5 tests. FR-002 remains planned in main and source-draft in branch. No storage/UI merge or APK.

## B2-R3 Android evidence / FP-003B-D1
B2-R3 source b4d66da418089180c4f395cec3872206b7375167, run 49278576196/job 151618164126: SUCCESS. Downloaded diagnostics 16747914649; verified ZIP CRC and JUnit: 22/22 unit + 9/9 Android instrumentation, zero failures/errors/skips. Android 15/API35 x86_64 emulator page size 4096. Six storage cases plus three v2 cases passed, including actual encrypted migration from v1 fixture, fields and audit, reopen, missing/tampered key and rollback. Static manifest/CRC/zipalign/ELF passed. Exact generated Room schema v2 archived at tests/storage/2.json, SHA256 f865f7da7292e7bcbe95d95540434aed36f92950b686b79dd916a268d944b2b3, Git blob a30c3ccec649f6a543f242f11dbed8ee8bbdd506, identity 5bcbb86350b77def644b4800decb1d33. Evidence is limited to this B2-R3 source and emulator; separate v1 runtime, R4, 16KB runtime, physical devices, real data and production approval are not accepted. R4 main 49279648436 failed after three KSP implementation resolution attempts. R4 B2 49279669829 still compiling at inspection. R5 restores settings.gradle.kts from the successful B2-R3 source, retains post-compile cache and bounded retries, refreshes dependencies on retry and reports official Maven Central POM HTTP status. No dependency version change or disabled tests.
FR-004/009/010/013/022 and NFR-005/010/013 have partial runtime evidence on isolated source; full acceptance remains open. NFR-016 static passes, 16KB runtime open. NFR-015/017 release gates open.
FP-003B-D1 separate branch finpocket/fp-003b-goals, commit c50d214e9be290f5849eaee2b426b4f25c16aeb5: savings calculation domain, 6/6 local JVM contract groups passed with exact tested blobs verified. FR-003/001/004, NFR-013. Provisional convention: eligible current date and deadline included, with deadline added if off cadence. No wallet linkage, persistent storage, UI or Android build; no merge or APK until acceptance. Budget FP-003A-D1 remains separate.

## FP-002C-B2 promotion evidence
B1-R5 run 49281313461 job 151624576796 SUCCESS; diagnostics 16749865497 downloaded CRC and JUnit verified: 22/22 unit, 6/6 Android, no failures/errors/skips. B2-R4 run 49279669829 job 151622521767 SUCCESS; diagnostics 16748870359 downloaded CRC and JUnit verified: 22/22 unit, 9/9 Android, no failures/errors/skips. Both passed lint and unsigned APK/AAB CRC/manifest/zipalign/ELF. Promote exact tested B2 application source files to main, preserve R5 working settings/CI and unrelated projects. Commit both exact Room schema baselines (v1 blob 48b185f678dd2a62c8ddecb6d782fefd326c5a5f; v2 a30c3ccec649f6a543f242f11dbed8ee8bbdd506). Combined main commit must pass fresh CI; no claim of production security or new signed APK. FP-002C-B3 can proceed in isolated branch: synthetic persistence UI, atomic command repository and restart/error tests; no real data or data-bearing public preview until signing/device/privacy gates.
FR-004/009/010/013/022 and NFR-005/010/013: tested encrypted repository and migration subsets. Full UI, extended fields, undo and release acceptance remain open.

## B3 parallel integration draft
FP-002C-B3 draft branch finpocket/fp-002c-b3, source dcb4f06fe7af637b6e3a328845dc8829e6a3f839, run 49283936752. Typed journal commands and atomic encrypted repository connected to Compose debug-only synthetic sandbox; loading/save confirmation and explicit recovery/reload, no blind replay, missing DB with existing envelope fails closed. Four new Android repository integration tests. Release and phoneTest persistence flags false. Source compile/runtime not yet verified. Promoted main B2 source e68c9af20af0c59ad51bcb6eb3d130c4d86b9751 validation run 49283477627 in progress at inspection. Do not distribute or merge B3 before acceptance, durable signing/privacy gates for data-bearing builds; no real records. FR-001/004/007/009/010/013/019/022 and NFR-004/005/010/013, SEC-20. Next: inspect both runs, fix exact failures, actual debug UI lifecycle tests; then budget/goals UI.

## B3 repository PASS / FP-003AB-UI1 source
Promoted B2 main validation run 49283477627 SUCCESS. B3 source dcb4f06fe7af637b6e3a328845dc8829e6a3f839 run 49283936752/job 151633565579 SUCCESS. Downloaded diagnostics 16749332998 ZIP CRC and JUnit XML independently verified: 22/22 unit and 13/13 Android tests, zero failures/errors/skips; Android 15/API35 x86_64 page size 4096. All repository command integration cases passed, including stale write rejection, atomic sample, reopen, missing DB and key protection. Compilation/lint/unsigned APK/AAB/static 16KB inspection passed. This is repository-level emulator acceptance, not full UI lifecycle, physical-device/16KB runtime, privacy or production approval.
B3-R1 commit 65cd6ae320a10046363349ab1ddb96567b0dd827 adds Compose semantics lifecycle tests for sample/edit/recreate/language/reload and corrupt-key recovery, pinned BOM test dependency and quick-action correction. CI run 49285398350 compiling at inspection. FP-003AB-UI1 commit 0f03c7bd2ab6c2466f404cfc9ff1467a4312d644 in same branch finpocket/fp-002c-b3 integrates exact tested budget and goals domain blobs, new PlanningBook plus two unit cases, localized budget and savings screens with interactive create/edit/copy/rollover and fictional allocations. Expected 35 unit + 15 Android cases; combined run 49286001948 pending at inspection. Planner remains session-only, no wallet linkage or real data, no production persistence. FR-002/003/001/004/005/007/009/010/013/019/022, NFR-004/005/010/013, SEC-20. Next: check both CI results, fix failures, UI planner smoke tests, then promote accepted code and persistent planner schema. Signed APK gate remains open; latest installable synthetic preview 0.2.3.

## B3-R1 verified UI subset
B3-R1 source 65cd6ae320a10046363349ab1ddb96567b0dd827 run 49285398350 job 151638620601 SUCCESS; diagnostics artifact 16749663930 downloaded, ZIP CRC and JUnit XML verified: 22/22 unit, 15/15 Android, zero failures/errors/skips. Both JournalLifecycleTest cases passed: UI load sample/edit, Activity recreate, language switch, discard cached snapshot and reload actual DB, corrupted envelope shows recovery without resetting. API35 x86_64 4096-byte pages. Compile/lint/unsigned APK/AAB/static 16KB gates passed. Actual process kill, physical device and 16KB runtime remain open. Promote exactly tested B3-R1 source and tests to main (not the newer unverified planner UI). Release/phoneTest remain memory-only. No distribution or real-data approval. Combined planner UI commit 0f03c7b, run 49286001948 now running in integration branch. Next: Room v3 additive planner persistence draft and tests; keep isolated pending planner CI, then connect UI.
FR-004/007/019/022 and NFR-005/010/013, SEC-20: debug journal lifecycle subset verified, full requirements remain open.

## FP-003AB-P1 source checkpoint
FP-003AB-P1 draft commit 5ca460c974b458d8781eec78bbd242bddd9aaa78 on existing finpocket/fp-002c-b3 branch. Adds Room v3 (10 tables), additive migration, planner commands, unique budget scope, goal/currency FK and append-only movement history. Exact local host SQLite schema/migration contract 5/5 PASS, v2 baseline SHA256 and tested migration/test blobs confirmed. Three new Android cases; expected 35 unit/18 instrumentation; actual CI run 49287146246 pending. Previous UI1 run 49286001948 compiling; promoted main B3-R1 run 49286747460 in progress. No previous running workflow cancelled. FR-002/003/009/013/022, NFR-005/010/013, SEC-07/20. Provisional explicit positive rollover snapshot, no retroactive recalculation. Next: check these runs, capture generated v3 schema, connect persistent planner to debug UI, add UI smoke tests, then FP-003C. No signed APK or real data.

## D21 / P2 package evidence
Package 1 / FP-003AB-P2 source commit 10a12955b7e4a6ea652a7880877d46a1ca54f5df, branch finpocket/fp-002c-b3, run 49288086591 pending. UI1 run 49286001948 FAILED lintRelease (literal % in Azerbaijani budget_warning resource, StringFormatInvalid); fixed all three locales without disabling lint. Promoted main B3-R1 run 49286747460 SUCCESS (compile, unit, lint, static inspection, instrumentation). P1 run 49287146246 still compiling at inspection. P2 connects journal and planner via coherent FinanceSnapshot, atomic Room snapshot validation, same serialized worker, no replay/reset, persisted debug planner, category protection and stale cross-module rejection; UI language/recreate/reload and stale-write tests added. Expected 35 JVM and 20 Android tests, not results. Existing verified 22/22 JVM and 15/15 Android B3-R1 evidence remains. Next: check P1/P2 actual results, repair failures, archive generated v3 schema, complete linked wallet allocation/transfer reconciliation (FR-003/004/013) and promote verified package. Release/phoneTest memory-only. No new signed APK; owner signing/warning/privacy, physical device and 16KB runtime gates open.
