# Changelog
## 0.0.1 foundation — 2026-12-14
- Captured approved product decisions, requirements, architecture, QA, risks, compliance and monetization.
- Added initial uncompiled Kotlin money/savings domain and Android project scaffold.
- No installable release or Play review; all acceptance tests pending.

## FP-SEC-001 — 2026-12-14
- Added 20 mandatory security requirements, nine verification groups, secure build/signing and incident response plan.
- Explicitly disabled cleartext network traffic in scaffold manifest.
- Security implementation and testing pending; no APK release.

## 0.1.0 candidate / FP-001A — 2026-12-14
- Added five-tab Compose shell, onboarding, language selector, persistent light/dark/system theme, AZ/EN/RU resources.
- Added isolated debug package, pinned Gradle distribution checksum and dedicated CI verification/publish definition.
- No live ads, notification access, networking or real financial storage.
- Build and UAT not yet verified. Not a released APK.

## 0.1.0 test release / FP-001B — 2026-12-14
- CI build, unit tests, lint, v2 signature, CRC and ZIP parity passed; published artifacts at builds/v0.1.0.
- Independent local download verified SHA-256 and Git blob hashes against publication commit c31e2214e3e2762d0a2deb57737f37d38228e1e1.
- Owner phone UAT pending; test-only debug signature, no financial data or live ads.

## FP-SEC-002 / FP-002A — 2026-12-14
- Recorded owner-reported installation warning; UAT blocked pending diagnosis.
- Enabled R8 release build configuration; changed default CI to compile/test/lint and validate unsigned release APK/AAB only, no publication.
- Added pure Kotlin ledger domain and unit tests for per-currency accounting, transfers, validation and duplicate prevention. No storage or journal UI yet.
- No new signed release; signing and actual Play testing pending.

## FP-002B / 0.2.1 source candidate — 2026-12-14
- Added synthetic in-memory interactive journal, per-currency overview, wallets, category/subcategory management and category-scoped text fields with validation and reference-safe deletion.
- Added unit tests and AZ/EN/RU labels. No persistent finance data, no real-data use, no signed distribution. CI and device tests pending.

## FP-002B-CI-R1 — 2026-12-14
- Confirmed both 0.2.x validation failures were dependency-resolution HTTP 429 from Maven Central, before Kotlin compilation.
- Added pinned Gradle dependency cache, bounded rate-limit retry/backoff, build diagnostics and explicit failure handling.
- Recorded owner preference for immutable GitHub APK download links. No new installable artifact or passed validation claimed.

## FP-002C-A / 0.2.2 source candidate — 2026-12-14
- Confirmed 0.2.1 CI-R1 successful (compile, tests, lint, R8, unsigned APK/AAB inspection); separate local JVM smoke 14 groups and 1000 seeded cases PASS.
- Added five custom field types, validation, rename, wallet rename/delete unused and in-memory before/after audit history with localized UI. Added tests and encrypted storage design.
- 0.2.2 CI pending. No persistent storage or signed distribution; warning triage and signing still open.

## FP-002C-A-R1 — 2026-12-14
- Identified actual 0.2.2 compile failure in Boolean custom-field picker (run 49262028299), not a dependency HTTP 429 error.
- Replaced malformed inline expression with explicit localized choices and callback. New validation pending.
- Researched SDK36-compatible SQLCipher/Room candidate versions and documented validation gates. No encryption implementation or APK distribution in this repair.

## FP-SIGN-001 — 2026-12-14
- Added manual protected non-debuggable phone-test build/signing path with pinned certificate fingerprint and verified versioned publication; no debug fallback.
- Added owner setup instructions. Installation warning triage, signing environment configuration and CI execution still pending; no APK delivered.

## FP-SIGN-002 — 2026-12-14
- Confirmed corrected 0.2.2 unsigned validation succeeded in run 49262511320.
- Added one-off synthetic phone-test artifact workflow with ephemeral test signing, verified non-debuggable package, APK/ZIP parity and checksums. No production release; new test artifact pending.

## FP-SIGN-002B — 2026-12-14
- Verified 0.2.2 synthetic phone preview build and signature in CI run 49263638850, artifact 16740135207; independently checked downloaded APK/ZIP hashes, CRC and parity.
- Delivered test APK/ZIP in chat, temporary signer; no public binary release, real data, Play approval or device UAT claim.

## FP-UX-001 / 0.2.3 candidate — 2026-12-14
- Redesigned main Compose dashboard and navigation, currency-specific balance, direct quick-entry actions, month comparisons, recent operations and optional synthetic fixture.
- Added vector icons, three-locale labels and fixture reconciliation test. Existing ledger retained, no real-data storage. Build/UAT pending.

## FP-UX-001-R1 / 0.2.3 — 2026-12-14
- Corrected Compose LocalContextConfigurationRead lint error in dashboard month localization by using LocalConfiguration. Both previous validation and preview jobs failed on this issue; no APK released. Kept lint enabled; retriggered both checks. New results pending.

## FP-002C-B1 / 0.2.4 candidate — 2026-12-14
- Verified and delivered 0.2.3 R1 synthetic preview APK/ZIP after successful CI (see test evidence).
- Added isolated Room/SQLCipher storage source, Keystore-wrapped random key, preserving error handler, four relational tables, transaction/audit operations and instrumentation tests. Not exposed to UI; build/runtime/security verification pending.

## FP-002C-B1-R1 / 0.2.4 — 2026-12-14
- Diagnosed unresolved KSP plugin 2.3.15 from failed validation; selected published Kotlin-matched KSP 2.2.21-2.0.4.
- Made storage close idempotent and serialized with operations; added regression and API-compatible header read.
- Added CI execution of storage instrumentation on API35 x86_64 and native alignment check. Actual build/test results pending; no new signed APK.

## D20 — requirements traceability checkpoint
- Mapped FR-001..024 and NFR-001..019 to actual scope, roadmap and acceptance gates; added detailed storage/budget/goals/calendar sequence and owner reporting rule.
- R1 validation still running at inspection. Documentation/reporting update only; no new APK or functionality claim.

## FP-002C-B1-R2 / 0.2.4
- Verified R1 source compile, 22 unit tests, lint (0 errors, 19 warnings, 1 hint), unsigned APK/AAB and zipalign; emulator stopped before tests because adb was not on PATH.
- Fixed emulator SDK tool path and added 64-bit ELF LOAD alignment gate for APK and AAB with five self-tests; added rollback regression for storage mutation. R2 CI not yet verified; no installable APK.

## FP-002C-B1-R2 — migration baseline
- Preserved exact Room v1 schema from compiler artifact, verified Git blob and SHA-256.
- Added five host SQLite schema/constraint tests; all passed locally. Android runtime and encryption acceptance still open, no new APK.

## FP-002C-B1-R3 — emulator setup
- R2 static validation passed; Android runtime blocked by missing AVD registry, before test execution.
- Extracted shared emulator script with explicit AVD paths, discovery check, bounded boot, failure diagnostics and fixed serial. No runtime pass or APK claimed.

## R4 — dependency reliability
- Diagnosed repeat KSP resolution failure; use the same officially published implementation module and keep versions pinned. Save verified compile cache before Android runtime tests; bounded retry on recognized dependency failures.
- No Android runtime acceptance or APK claim.

## FP-002C-B2-R3 — runtime evidence and R5
B2-R3 source b4d66da418089180c4f395cec3872206b7375167, run 49278576196/job 151618164126: SUCCESS. Downloaded diagnostics 16747914649; verified ZIP CRC and JUnit: 22/22 unit + 9/9 Android instrumentation, zero failures/errors/skips. Android 15/API35 x86_64 emulator page size 4096. Six storage cases plus three v2 cases passed, including actual encrypted migration from v1 fixture, fields and audit, reopen, missing/tampered key and rollback. Static manifest/CRC/zipalign/ELF passed. Exact generated Room schema v2 archived at tests/storage/2.json, SHA256 f865f7da7292e7bcbe95d95540434aed36f92950b686b79dd916a268d944b2b3, Git blob a30c3ccec649f6a543f242f11dbed8ee8bbdd506, identity 5bcbb86350b77def644b4800decb1d33. Evidence is limited to this B2-R3 source and emulator; separate v1 runtime, R4, 16KB runtime, physical devices, real data and production approval are not accepted. R4 main 49279648436 failed after three KSP implementation resolution attempts. R4 B2 49279669829 still compiling at inspection. R5 restores settings.gradle.kts from the successful B2-R3 source, retains post-compile cache and bounded retries, refreshes dependencies on retry and reports official Maven Central POM HTTP status. No dependency version change or disabled tests.
FP-003B-D1 separate branch finpocket/fp-003b-goals, commit c50d214e9be290f5849eaee2b426b4f25c16aeb5: savings calculation domain, 6/6 local JVM contract groups passed with exact tested blobs verified. FR-003/001/004, NFR-013. Provisional convention: eligible current date and deadline included, with deadline added if off cadence. No wallet linkage, persistent storage, UI or Android build; no merge or APK until acceptance. Budget FP-003A-D1 remains separate.

## FP-002C-B2 — promotion
B1-R5 run 49281313461 job 151624576796 SUCCESS; diagnostics 16749865497 downloaded CRC and JUnit verified: 22/22 unit, 6/6 Android, no failures/errors/skips. B2-R4 run 49279669829 job 151622521767 SUCCESS; diagnostics 16748870359 downloaded CRC and JUnit verified: 22/22 unit, 9/9 Android, no failures/errors/skips. Both passed lint and unsigned APK/AAB CRC/manifest/zipalign/ELF. Promote exact tested B2 application source files to main, preserve R5 working settings/CI and unrelated projects. Commit both exact Room schema baselines (v1 blob 48b185f678dd2a62c8ddecb6d782fefd326c5a5f; v2 a30c3ccec649f6a543f242f11dbed8ee8bbdd506). Combined main commit must pass fresh CI; no claim of production security or new signed APK. FP-002C-B3 can proceed in isolated branch: synthetic persistence UI, atomic command repository and restart/error tests; no real data or data-bearing public preview until signing/device/privacy gates.

## B3 repository acceptance and planning UI draft
Promoted B2 main validation run 49283477627 SUCCESS. B3 source dcb4f06fe7af637b6e3a328845dc8829e6a3f839 run 49283936752/job 151633565579 SUCCESS. Downloaded diagnostics 16749332998 ZIP CRC and JUnit XML independently verified: 22/22 unit and 13/13 Android tests, zero failures/errors/skips; Android 15/API35 x86_64 page size 4096. All repository command integration cases passed, including stale write rejection, atomic sample, reopen, missing DB and key protection. Compilation/lint/unsigned APK/AAB/static 16KB inspection passed. This is repository-level emulator acceptance, not full UI lifecycle, physical-device/16KB runtime, privacy or production approval.
B3-R1 commit 65cd6ae320a10046363349ab1ddb96567b0dd827 adds Compose semantics lifecycle tests for sample/edit/recreate/language/reload and corrupt-key recovery, pinned BOM test dependency and quick-action correction. CI run 49285398350 compiling at inspection. FP-003AB-UI1 commit 0f03c7bd2ab6c2466f404cfc9ff1467a4312d644 in same branch finpocket/fp-002c-b3 integrates exact tested budget and goals domain blobs, new PlanningBook plus two unit cases, localized budget and savings screens with interactive create/edit/copy/rollover and fictional allocations. Expected 35 unit + 15 Android cases; combined run 49286001948 pending at inspection. Planner remains session-only, no wallet linkage or real data, no production persistence. FR-002/003/001/004/005/007/009/010/013/019/022, NFR-004/005/010/013, SEC-20. Next: check both CI results, fix failures, UI planner smoke tests, then promote accepted code and persistent planner schema. Signed APK gate remains open; latest installable synthetic preview 0.2.3.

## B3-R1 — UI lifecycle PASS and promotion
B3-R1 source 65cd6ae320a10046363349ab1ddb96567b0dd827 run 49285398350 job 151638620601 SUCCESS; diagnostics artifact 16749663930 downloaded, ZIP CRC and JUnit XML verified: 22/22 unit, 15/15 Android, zero failures/errors/skips. Both JournalLifecycleTest cases passed: UI load sample/edit, Activity recreate, language switch, discard cached snapshot and reload actual DB, corrupted envelope shows recovery without resetting. API35 x86_64 4096-byte pages. Compile/lint/unsigned APK/AAB/static 16KB gates passed. Actual process kill, physical device and 16KB runtime remain open. Promote exactly tested B3-R1 source and tests to main (not the newer unverified planner UI). Release/phoneTest remain memory-only. No distribution or real-data approval. Combined planner UI commit 0f03c7b, run 49286001948 now running in integration branch. Next: Room v3 additive planner persistence draft and tests; keep isolated pending planner CI, then connect UI.

## D21 / P2 package checkpoint
Package 1 / FP-003AB-P2 source commit 10a12955b7e4a6ea652a7880877d46a1ca54f5df, branch finpocket/fp-002c-b3, run 49288086591 pending. UI1 run 49286001948 FAILED lintRelease (literal % in Azerbaijani budget_warning resource, StringFormatInvalid); fixed all three locales without disabling lint. Promoted main B3-R1 run 49286747460 SUCCESS (compile, unit, lint, static inspection, instrumentation). P1 run 49287146246 still compiling at inspection. P2 connects journal and planner via coherent FinanceSnapshot, atomic Room snapshot validation, same serialized worker, no replay/reset, persisted debug planner, category protection and stale cross-module rejection; UI language/recreate/reload and stale-write tests added. Expected 35 JVM and 20 Android tests, not results. Existing verified 22/22 JVM and 15/15 Android B3-R1 evidence remains. Next: check P1/P2 actual results, repair failures, archive generated v3 schema, complete linked wallet allocation/transfer reconciliation (FR-003/004/013) and promote verified package. Release/phoneTest memory-only. No new signed APK; owner signing/warning/privacy, physical device and 16KB runtime gates open.

## P2 verified / promotion
Package 1 P2 run 49288086591 job 151648644920 SUCCESS at source 10a12955b7e4a6ea652a7880877d46a1ca54f5df. Downloaded diagnostics 16752091844 ZIP CRC and JUnit XML verified: 35/35 unit tests and 20/20 Android cases, zero failures/errors/skips. API35 x86_64 4096-byte pages. Actual encrypted v2->v3 migration, journal/planner persistence, budget/goal UI, Activity recreate, language/reload, stale cross-module rejection all passed. Static package/ELF/zipalign and lint gates passed. Exact generated Room v3 schema archived: identity 936d2f70d5f5aba1d723da50f094ebb2, SHA256 53ea7d20e3a3ca6a3e4e51db6efbe2f063d927b43e0f85d306f8a1f04e131c4c, Git blob 485be6742900aef0fb261fd2a59ff27701265dc1 verified byte-equivalent. Promote tested P2 application/tests, retain main workflow and D21 documents. Prior P1 run 49287146246 failed; P2 supersedes it. Combined main requires own validation. Next P3: linked goal reserve wallets and journal transfers, no duplicate expense, existing unlinked plans retained without fabricated movements. Real process-kill, device/16KB runtime, privacy/production and persistent signing gates open. Release/phoneTest memory-only. No new installable APK.

## Package 1 P3-R1 candidate
Package 1 P3/P3-R1 source checkpoints: 626bec789affeff03272101a05762e49ec76d572 and d0ab1fb4c7e2d42b23ef7710f3d517ad221dd0fc, integration branch finpocket/fp-002c-b3. New Room v4 migration adds goal_wallet_links and goal_transfer_links (12 tables). Linked zero-start goal creates a reserved wallet; contributions/withdrawals post one same-currency journal transfer and immutable movement/link/audit atomically. Reject duplicate/stale, insufficient balance, cross-currency, direct edit/delete, removal of last ordinary wallet and archive with positive reserve. Old standalone goals remain unchanged. Default linked mode and explicit standalone option; no external bank action. P3-R1 adds real Compose linked lifecycle test; candidate has 40 unit + 23 Android tests expected, NOT results. P3 run 49294020091; P3-R1 run 49294239681 (pending); promoted P2 main run 49293469705 status in_progress / not complete. Verified P2 35/35 unit and 20/20 instrumentation (49288086591), v3 exact schema committed. Previous P1 lint failure was same literal-percent issue fixed in P2. Next: inspect P3/P3-R1 CI, fix exact failures, archive generated v4 schema only after actual build, promote verified code; then Package 2 calendar and analytics. Release and phoneTest memory-only, no new signed APK, owner signing/device/16KB runtime/privacy gates remain open.

## Package 1 P3 verified / Package 2 D1
Package 1 P3 source 626bec789affeff03272101a05762e49ec76d572 run 49294020091/job 151668536045 SUCCESS: downloaded diagnostics 16754078888 ZIP CRC verified; JUnit XML totals 39/39 unit and 22/22 Android, zero failures/errors/skips. API35 x86_64 page size 4096. Both GoalWalletStorageTest cases pass (linked transfers atomic/reopen; encrypted v3 migration preserving standalone goals), all four GoalWalletTest cases pass. Promoted P2 main run 49293469705 SUCCESS. Archive exact compiler-generated Room v4 schema from P3 diagnostics: identity 5a40a3a8e386d785f57f5b34566ab555, SHA256 f098e53fda2c80bf2af13aaffebd12afd2044937bd854cac5585b7542c397d3a, Git blob d5ce021df445b05ee8cf9df5e0b58fbe8365610f (26847 bytes). P3-R1 source d0ab1fb4c7e2d42b23ef7710f3d517ad221dd0fc run 49294239681 remains in_progress at inspection; expected 40 JVM and 23 Android, not verified results. Do not promote P3-R1 until its actual linked UI test and remaining gate pass. Main remains tested P2 runtime code. No signed APK or production/physical-device/16KB runtime approval.
Package 2 / FP-003C-D1 source c6dda6e825068c7062abbb82c210e0748687097d in branch finpocket/fp-003c-calendar-analytics, isolated from package 1. Analytics day/week/month/year per currency with ledger reconciliation and category history, calendar once/daily/weekly/monthly/yearly anchored schedules, explicit time zones/DST, stable occurrence identity and state previews, forecast actual plus unposted known schedules. Local Kotlin 1.9.0/Java 21 test contracts 6/6 PASS. Exact tested Money/Ledger and source Git blobs verified: AnalyticsMath f7442b9c2e30cb61d0994e87cd1988c711092b14, CalendarMath 5438640ca7fc3fa9463d219d05ddfc207b61c4f2, CalendarAnalyticsContract b0d7d757554176d45eb478754b407ebf438c0db7. FR-005/006/001/023/024, NFR-013/014. Calculation-only; no actual reminders, durable idempotency, manual duplicate resolution, Android integration, schedule UI, or posting. Forecast is deterministic known schedules, not statistical prediction. Next: inspect P3-R1 and promote exact tested code, include archived v4 in Android schemas, integrate calendar domain, persistent schedule/occurrence state and localized UI; then permission-safe reminders and actual tests. Package 1 final gate still open. Packages 3–6 remain planned.

## Package 1 P3-R1 verified promotion
Package 1 P3-R1 run 49294239681 / job 151674102795 SUCCESS, exact source d0ab1fb4c7e2d42b23ef7710f3d517ad221dd0fc. Downloaded diagnostics 16756385556 ZIP CRC and XML inspected: 40/40 unit, 23/23 Android, zero failures/errors/skips. API35 x86_64 4096-byte pages. Linked goal UI and ordinary wallet regression passed. Room v4 exact generated schema SHA256 f098e53fda2c80bf2af13aaffebd12afd2044937bd854cac5585b7542c397d3a, blob d5ce021df445b05ee8cf9df5e0b58fbe8365610f. Promote exact tested application and tests, preserve main CI and other projects. Package 1 core synthetic functional emulator gate passed, not full production requirement acceptance: outstanding extended field/journal features, physical-device/16KB runtime, real process kill, independent security/privacy and owner-controlled signing. Release/phoneTest remain memory-only. New main CI required. Package 2 D1 isolated draft c6dda6e825068c7062abbb82c210e0748687097d (6/6 local contract groups); next durable calendar/analytics integration. No new installable APK.


## Package 2 FP-003C-D2 — candidate
Package 2 / FP-003C-D2 candidate based on promoted P3-R1 main 6371f42f5c6629bfca8ca3e8e5c6ecb43b4bce60. Copy exact D1 math/contracts from c6dda6e825068c7062abbb82c210e0748687097d. Add encrypted Room v5 schedule/occurrence tables and additive 4->5 migration; manual post, match an exact unlinked manual entry, explicit separate confirmation, and skip tombstones. Posting/field validation/audit/decision are one transaction; unique entry linkage, stale snapshot rejection, reserved IDs and edit/delete protection. Three new Android storage tests written, not yet executed. No generated v5 schema archived until actual compiler evidence; direct v4 migration regression, UI, schedule term editing/reversal, notifications, device and production gates remain open. Disabled schedules suppress future previews; history remains durable. Synthetic debug storage only; release/phoneTest unchanged. FR-005/006/001/004/022/023, NFR-005/010/013/014, SEC-01/07/16/20. No APK publication.


## FP-003C-D2-R1
FP-003C-D2-R1: main validation 49298083734 failed before instrumentation: Maven Central HTTP 429 resolving UTP host transitive dependencies; compile/unit/lint/unsigned inspection passed. Exact main failed-job rerun requested successfully. Candidate branch push trigger enabled for read-only validation only; bounded three-attempt retry for recognized UTP remote failures with no XML/started tests, 90/180-second backoff, preserve every attempt, no dependency refresh; full v3 UTP cache saved only after device gate success. Add encrypted actual v4 fixture migration covering journal, field, audit, budget, linked goal, reserve and transfer, reopen, plus explicit separate confirmation test. Reject historical scheduled-ID reuse and require one immutable CREATE audit for posted resolutions. New code and five total D2 Android tests await actual CI; no generated v5 schema or new APK. FR-004/005/006/022/023, NFR-010/013/014/015/016/017, SEC-01/07/12/16/20. No production/security acceptance.


## D2-R1-QA — verified repeat and archived host test
D2-R1-QA evidence: repeated main validation run 49298083734 / job 151689148256 completed SUCCESS. Independently downloaded exact diagnostics artifact 16759892616 and verified ZIP CRC and JUnit XML: 40/40 JVM and 23/23 Android passed, zero failures/errors/skips, API35 x86_64 4096-byte pages. Room v4 schema SHA256 f098e53fda2c80bf2af13aaffebd12afd2044937bd854cac5585b7542c397d3a matches archived schema. Published the exact locally executed host migration test at tests/storage/test_schedule_migration.py (commit ba19eeadedd7f5170594a3a41bbea01ceabef51a; fetched blob 4df36791c9142b4b27a91b8d8c6d1cada49fc87d verified against local; repeated 8/8 PASS SQLite 3.46.1). Candidate source 8a4dfa3dd66dcc277abb202e9c5bcbdeafe9e546 / run 49300148871 / job 151695061862: compile, unit test task, lint, unsigned APK/AAB and static validation SUCCESS; instrumentation in progress, exact JUnit counts and v5 schema not yet inspected. No candidate promotion, no UI integration, no new APK. Next: inspect exact candidate artifact, archive v5 schema only on actual success, then D3. FR-004/005/006/022/023; NFR-010/013/014/016/017; SEC-01/07/16/20. Physical device, 16KB runtime, owner signing and independent security review remain open.


## Package 2 FP-003C-D3–D5
Package 2 large batch FP-003C-D3–D5: storage gate VERIFIED for exact D2-R1 source 8a4dfa3dd66dcc277abb202e9c5bcbdeafe9e546, run 49300148871/job 151695061862 SUCCESS. Downloaded diagnostics artifact 16759464522 ZIP CRC checked and JUnit XML counted: 46/46 JVM, 28/28 Android (including all five ScheduleStorageTest cases), zero failures/errors/skips, API35 x86_64 4096-byte pages. Generated Room v5 identity bceb0725e464dde64d3c1caa320b14d7, 14 entities, SHA256 b3812060e80dda483bd1c5cb02f56e692ce47e19763b0ce54c1d00859ba3d4d7, Git blob 3714b9cb993c28e169e9d29c7cf278abed20a43a, exact 33879 bytes archived. D3–D5 integrated source candidate on separate branch finpocket/fp-003c-ui: localized month calendar, selection, schedule form with dates/timezone/recurrence/interval/end, pause/resume/history, explicit post/match/skip and separate confirmation, typed existing fields, unified optimistic UI session with encrypted debug storage, day/week/month/year reporting, exact category/currency filters, bars, actual versus known planned cash flow, in-app due/conflict signals. No OS alarm or notification permission, no automated journal posting or bank activity. Release/phoneTest remain memory-only. Three new JVM and two new Compose lifecycle tests written, not run. UI/100k performance/real process kill/device/16KB runtime/security review/owner signing remain open. No APK publication; latest installable preview 0.2.3. FR-001/004/005/006/007/010/013/019/022/023/024, NFR-005/006/007/008/010/013/014/016/017, SEC-01/07/09/16/20. Main unchanged pending complete integrated validation; packages 3–6 remain planned.


## FP-RC-001 — product-mode acceptance
FP-RC-001 (owner request: product-mode release for closed end-user acceptance, not preview). Integrated D3-D5 exact source 3280866d8b283a50cd13ebaea05648a415361b76 run 49304491105/job 151705194940 SUCCESS; diagnostics artifact 16761646505 downloaded, ZIP CRC and XML verified: 49/49 JVM and 30/30 Android tests, no errors/failures/skips. Release source candidate 0.3.0-rc1 / code 8: enable persistent Room/SQLCipher and user-mode UI for production release ID com.finpocket.budget and isolated non-debuggable userAcceptance ID com.finpocket.budget.uat; preserve prior .test variants and their fixture tests. No demo data loader in user-mode UI or session; zero initial accounts; clean localized names, no preview badge/banners; explicit closed-test notice during onboarding and settings only. API33+ recent-app screenshots disabled; no new permissions. Existing encrypted storage, ledger caps, no PIN/backup/export/reversal/OS reminders yet. Public production gate remains BLOCKED. Actual userAcceptance artifact requires successful RC CI, owner-controlled persistent signing, unresolved install-warning review and private test delivery; never sign production package with ephemeral certificate. Do not claim RC tests passed until exact run checked.


FP-RC-001 CI/signing integration: exact RC branch compile release APK/AAB and separate R8 UAT APK; inspect manifest/CRC/zipalign, run full debug regression and isolated non-debuggable UAT emulator smoke (new budget then actual force-stop/relaunch). Disposable CI key remains only inside emulator job, never publish it or any signed CI smoke APK. Owner signing workflow existing finpocket-phone-test.yml on RC branch requires exact-SHA successful RC validation, warning_reviewed, protected environment finpocket-uat, persistent owner UAT key secrets and pinned certificate fingerprint; uploads verified APK+ZIP+checksums to workflow artifact, no automatic public Git commit. Owner must configure environment/approve warning review and dispatch workflow; key never enters chat. New code/checks NOT RUN at commit. Public release remains blocked. Use fictional data only; no production ID with temporary key.


## FP-RC-001-UX4
FP-RC-001-UX4 (owner requested 4 actual interface layouts, not just palette). Implemented persistent interface_mode preference, four stable modes Emerald/Banking, Intelligence/Analytics, Lifestyle/Planning, Minimal. All modes retain access to all five nav tabs, different ordering and content priorities; standard home preserved; report-first KPI/category summary, plan-first real budget/goal/calendar cards, entry-first flat recent list and large actions; light/dark theme independent. All use same immutable CalendarSnapshot and existing write commands; layout selection changes only appearance preference, never financial DB. 13 new strings per AZ/EN/RU. Add JVM mode contract and extend non-debuggable R8 emulator smoke to select every layout, confirm same 123 AZN budget and persist minimal mode across force-stop/relaunch. Source only: new tests not yet run. Existing signed release remains blocked on owner-controlled signer and unresolved FP-SEC-002 warning; no temporary UAT distribution. Local environment has Java but no Android SDK/Gradle; GitHub CI required. Keep 0.3.0-rc1/code 8 until first signed UAT; no main merge. FR-001/002/003/004/005/006/007/019; NFR usability/persistence and SEC-01/09/14/15/16/20.


## FP-RC-001-UX4-R1 — SDK archive recovery
FP-RC-001-UX4-R1: prior RC source 54df9a354d62db0128f3e0948df2f3499ff8cd89 run 49391045226/job 152015035120 completed FAILURE before emulator or app tests began: official sdkmanager reported 'Error on ZipFile unknown archive' while downloading Google APIs API35 x86_64 system image. Compile/unit/lint/unsigned manifest and package inspection succeeded; do not treat device gate as passed. New script retries only recognized official SDK download/archive faults up to three attempts, preserves attempt logs, requires installed system.img and package.xml, no skip of runtime tests. UX4 exact source 6286d5cf87a4494b4ba5af16af277dc3c708874f run 49392030006 in progress at inspection. This fix changes only CI and documentation. No signed APK. Owner-controlled UAT signing and FP-SEC-002 warning triage remain required.


## FP-QUICK-001
FP-QUICK-001: owner explicitly accepts debug APK for fictional-data phone usability testing. Separate quickTest build type, com.finpocket.budget.devtest, version 0.3.0-rc1-devtest code 8, end-user UI, four saved interface modes and encrypted local journal; fresh runner debug key, debuggable/no R8, not a release or production certificate. Independent push workflow builds APK + unit/lint/signature/manifest/alignment/CRC/hash and byte-identical ZIP without waiting for emulator; device acceptance remains unverified. Download artifact for private chat only. Prior install warning remains unresolved: stop if Android reports harmful app; never bypass protection. Do not use real financial data; debug certificate may change between builds. Main and owner-signed RC unchanged; no publication claim until artifact verified. FR-001/004/005/006/007/019; SEC-01/14/15/16/18/20.


## FP-UX5-A — integrated design kit
FP-UX5-A: 20 local vector category icons, search/preview/save; stable presentation-only settings with removal cleanup; three visual skins independent of four workflow layouts and dark/light; raised gradient balance card and icon selection motion, with opt-out. Follow-up integrates category badges into budget and calendar/reports and updates visible version 0.3.1-rc1. No change to Room v5 or amounts. Appearance settings are local and not yet part of portable encrypted backup. Native simulated depth only, no actual 3D models. CI for first source 6236147cd90707bc75c7dc80d06cc04382d025ea run 49472340091 in progress at inspection. Three locale resource reference checks passed (31 new keys each). New APK and device acceptance not yet verified. Next: direct picker during new-category creation, category color selection, wallet/goal graphics, editor/navigation refinement, physical UAT. FR-001/004/005/006/007/009/019; SEC-01/07/14/15/16/20. Temporary debug signature may not update previous installation; fictional data only.


## FP-UX5-B
FP-UX5-B: exact UX5-A source 260cfb7a7fee366cd8425884cd71624919931911 run 49472411455/job 152297081032 SUCCESS, artifact 16846444769 downloaded and locally verified CRC, APK/ZIP byte parity and SHA256 e1e1da87ae39e746cb2306c9c4241a5cd0d52e6b83d49f2b31f2cd4ce53b04b9, CI v2 Android Debug signature. APK 19013776 bytes. Physical-device acceptance not performed. New UX5-B 0.3.2-rc1-devtest code 10: amount-first entry with type chips; searchable category dialog with badges and exact kind filtering, archive handling retained; initial icon selection during category creation using a command-generated stable ID reused across preflight and repository write; local appearance preference remains separate from ledger, cleaned on reload if category absent. Native layered wallet illustration and direct wallet navigation in banking layout; savings badge, finite 320ms progress animation across home/planner/reports, reduced motion toggle respected. No real 3D models or donut charts yet. No Room migration or money math changes. New JVM stable ID and duplicate rejection tests written. New CI and manual device acceptance NOT RUN at commit. FR-001/004/005/006/007/009/019; SEC-01/07/14/15/16/20. Temporary debug signature may differ across versions; fictional data only. Next: verify exact 0.3.2 APK, check category creation/reopen and transfer flows on device, continue animated breakdown chart and navigation/accessibility polish.


## FP-DOC-P3-A — documentation-first checkpoint
FP-DOC-P3-A — owner requested documentation-first and defer visual redesign. Added docs/IMPLEMENTATION_BASELINE.md (all 24 FRs status), docs/FP-004_SRS.md (36 detailed requirements), docs/FP-004_DATA_CONTRACT.md (logical model/commands/invariants), tests/FP-004_ACCEPTANCE.md (35 planned acceptance cases), security/FP-004_PRIVACY_THREAT_MODEL.md (privacy and threat controls). Proposed detailed design only: all P3 tests NOT RUN, no notification permission or runtime code change; review-only initial scope, auto-add OFF, source profiles/retention/thresholds/physical schema remain open. Verified official Android NotificationListenerService and Google Play User Data policy 2026-12-15. Exact UX5-B source 3347e05b85cb9ee047aa3d4e298677120505ccd6 run 49474589575 SUCCESS; downloaded diagnostics counted 53/53 JVM, zero failures/errors/skips; artifact 16847969927 verified local CRC, APK/ZIP parity and SHA256, CI v2 Android Debug signer; no device run for this SHA. Public production remains BLOCKED. FP-UX5-C paused. Next FP-DOC-P4-A: detailed PIN/biometric, encrypted backup/restore, import/export, reset and recovery requirements; then cross-package consistency and approval. No new APK build for document-only commit. FR-008/011/012/022/023/024; NFR-004/005/006/007/010/012/013/014/018/019; SEC-01/04/06/07/08/10/16/20.
