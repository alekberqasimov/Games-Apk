# Roadmap
| Batch | Deliverable | Exit gate |
|---|---|---|
| FP-000 | Baseline documents, source scaffold | Commit and verify |
| FP-001 / 0.1 | Reproducible build, localized onboarding, navigation, themes | APK smoke test |
| FP-002 / 0.2 | Room ledger, accounts, categories, custom fields, audit | CRUD, migration, calculation tests |
| FP-003 / 0.3 | Budget, goals, calendar, analytics | Reconciliation and date tests |
| FP-004 / 0.4 | Consent-based detection, review inbox, dedup, subscriptions, rules | Real Android source tests; fallback |
| FP-005 / 0.5 | PIN/biometrics, secure backup, import/export | Restore, privacy, security tests |
| FP-006 / 0.6 | Achievements, AdMob/UMP test ads | Consent and layout tests |
| FP-009 / 0.9 | Localization, QA, store assets, policies | Release gate evidence |
| FP-010 / 1.0 | Signed APK/AAB, Play testing and submission | Owner approval and actual Play review |
| Later | Debt, calculators, XLSX/PDF, widgets, premium, cloud/family | Separate requirements and privacy review |

## D21 — large delivery packages (owner approved)
Original FP/FR/NFR identifiers and acceptance gates remain unchanged. Consolidate related work into these six deliverable packages. Do not skip blocked tests or claim percentage completion without measured acceptance.
| Package | Scope | Exit criteria | State at P2 |
|---|---|---|---|
| 1 | FP-002, FP-003A/B: journal, wallets, categories, fields, budgets, goals and encrypted storage | Combined calculations, migration, persistent UI, linked wallet transfers, reconciliation and verified build | In progress: B3-R1 accepted subset, P2 candidate |
| 2 | FP-003C: calendar, analytics, scheduled payments | Calendar/timezone, per-currency reconciliation, no duplicate posting and reminders | Planned |
| 3 | FP-004: notification detection, subscription management, review inbox, rules, dedup | Opt-in sources, tests, manual fallback, source privacy and revocation | Planned |
| 4 | FP-005: PIN/biometrics, encrypted backup/restore, import/export, deletion | Security and recovery tests, safe imports, privacy acceptance | Planned |
| 5 | FP-006 and UX/optimization: visual polish, accessibility, achievements, ads/consent | Responsive/localized UI, performance evidence, consent-safe test ads | Planned |
| 6 | FP-009/010: audit, signing, store assets, Google Play testing/submission | Security/privacy/compliance, owner signing, physical-device tests, actual Play acceptance | Planned |

## Latest package checkpoint
Package 1: P3 repository 39/39 JVM and 22/22 Android pass; P3-R1 actual linked UI gate pending. Package 2: FP-003C-D1 isolated pure analytics/calendar 6/6 local contracts pass; integration and reminders pending. Other packages unchanged.

Package 1 core functional emulator gate: PASS (40 unit + 23 Android). Package 2 integration begins; all release/privacy/device gates remain separate.


Package 2 D2: Room v5 candidate and manual calendar command boundary implemented in isolated branch; test execution pending. D3: localization, calendar/analytics screens, migration validation and reminder permission gates. Package 1 main and other projects unchanged.

D2-R1: candidate migration and CI reliability; no new acceptance until runtime results and generated schema reviewed.


## D2-R1-QA — verified repeat and archived host test
D2-R1-QA evidence: repeated main validation run 49298083734 / job 151689148256 completed SUCCESS. Independently downloaded exact diagnostics artifact 16759892616 and verified ZIP CRC and JUnit XML: 40/40 JVM and 23/23 Android passed, zero failures/errors/skips, API35 x86_64 4096-byte pages. Room v4 schema SHA256 f098e53fda2c80bf2af13aaffebd12afd2044937bd854cac5585b7542c397d3a matches archived schema. Published the exact locally executed host migration test at tests/storage/test_schedule_migration.py (commit ba19eeadedd7f5170594a3a41bbea01ceabef51a; fetched blob 4df36791c9142b4b27a91b8d8c6d1cada49fc87d verified against local; repeated 8/8 PASS SQLite 3.46.1). Candidate source 8a4dfa3dd66dcc277abb202e9c5bcbdeafe9e546 / run 49300148871 / job 151695061862: compile, unit test task, lint, unsigned APK/AAB and static validation SUCCESS; instrumentation in progress, exact JUnit counts and v5 schema not yet inspected. No candidate promotion, no UI integration, no new APK. Next: inspect exact candidate artifact, archive v5 schema only on actual success, then D3. FR-004/005/006/022/023; NFR-010/013/014/016/017; SEC-01/07/16/20. Physical device, 16KB runtime, owner signing and independent security review remain open.


Package 2 D2 storage gate PASS; D3–D5 calendar/analytics/in-app reminders integrated candidate; actual UI validation, schedule correction/versioning, OS reminder permission/revocation and full acceptance still open. Next integrated CI, QA and owner-signing gate.


## FP-RC-001 — product-mode acceptance
FP-RC-001 (owner request: product-mode release for closed end-user acceptance, not preview). Integrated D3-D5 exact source 3280866d8b283a50cd13ebaea05648a415361b76 run 49304491105/job 151705194940 SUCCESS; diagnostics artifact 16761646505 downloaded, ZIP CRC and XML verified: 49/49 JVM and 30/30 Android tests, no errors/failures/skips. Release source candidate 0.3.0-rc1 / code 8: enable persistent Room/SQLCipher and user-mode UI for production release ID com.finpocket.budget and isolated non-debuggable userAcceptance ID com.finpocket.budget.uat; preserve prior .test variants and their fixture tests. No demo data loader in user-mode UI or session; zero initial accounts; clean localized names, no preview badge/banners; explicit closed-test notice during onboarding and settings only. API33+ recent-app screenshots disabled; no new permissions. Existing encrypted storage, ledger caps, no PIN/backup/export/reversal/OS reminders yet. Public production gate remains BLOCKED. Actual userAcceptance artifact requires successful RC CI, owner-controlled persistent signing, unresolved install-warning review and private test delivery; never sign production package with ephemeral certificate. Do not claim RC tests passed until exact run checked.


## FP-RC-001-UX4
FP-RC-001-UX4 (owner requested 4 actual interface layouts, not just palette). Implemented persistent interface_mode preference, four stable modes Emerald/Banking, Intelligence/Analytics, Lifestyle/Planning, Minimal. All modes retain access to all five nav tabs, different ordering and content priorities; standard home preserved; report-first KPI/category summary, plan-first real budget/goal/calendar cards, entry-first flat recent list and large actions; light/dark theme independent. All use same immutable CalendarSnapshot and existing write commands; layout selection changes only appearance preference, never financial DB. 13 new strings per AZ/EN/RU. Add JVM mode contract and extend non-debuggable R8 emulator smoke to select every layout, confirm same 123 AZN budget and persist minimal mode across force-stop/relaunch. Source only: new tests not yet run. Existing signed release remains blocked on owner-controlled signer and unresolved FP-SEC-002 warning; no temporary UAT distribution. Local environment has Java but no Android SDK/Gradle; GitHub CI required. Keep 0.3.0-rc1/code 8 until first signed UAT; no main merge. FR-001/002/003/004/005/006/007/019; NFR usability/persistence and SEC-01/09/14/15/16/20.


## FP-QUICK-001
FP-QUICK-001: owner explicitly accepts debug APK for fictional-data phone usability testing. Separate quickTest build type, com.finpocket.budget.devtest, version 0.3.0-rc1-devtest code 8, end-user UI, four saved interface modes and encrypted local journal; fresh runner debug key, debuggable/no R8, not a release or production certificate. Independent push workflow builds APK + unit/lint/signature/manifest/alignment/CRC/hash and byte-identical ZIP without waiting for emulator; device acceptance remains unverified. Download artifact for private chat only. Prior install warning remains unresolved: stop if Android reports harmful app; never bypass protection. Do not use real financial data; debug certificate may change between builds. Main and owner-signed RC unchanged; no publication claim until artifact verified. FR-001/004/005/006/007/019; SEC-01/14/15/16/18/20.


## FP-UX5-A — integrated design kit
FP-UX5-A: 20 local vector category icons, search/preview/save; stable presentation-only settings with removal cleanup; three visual skins independent of four workflow layouts and dark/light; raised gradient balance card and icon selection motion, with opt-out. Follow-up integrates category badges into budget and calendar/reports and updates visible version 0.3.1-rc1. No change to Room v5 or amounts. Appearance settings are local and not yet part of portable encrypted backup. Native simulated depth only, no actual 3D models. CI for first source 6236147cd90707bc75c7dc80d06cc04382d025ea run 49472340091 in progress at inspection. Three locale resource reference checks passed (31 new keys each). New APK and device acceptance not yet verified. Next: direct picker during new-category creation, category color selection, wallet/goal graphics, editor/navigation refinement, physical UAT. FR-001/004/005/006/007/009/019; SEC-01/07/14/15/16/20. Temporary debug signature may not update previous installation; fictional data only.


## FP-UX5-B
FP-UX5-B: exact UX5-A source 260cfb7a7fee366cd8425884cd71624919931911 run 49472411455/job 152297081032 SUCCESS, artifact 16846444769 downloaded and locally verified CRC, APK/ZIP byte parity and SHA256 e1e1da87ae39e746cb2306c9c4241a5cd0d52e6b83d49f2b31f2cd4ce53b04b9, CI v2 Android Debug signature. APK 19013776 bytes. Physical-device acceptance not performed. New UX5-B 0.3.2-rc1-devtest code 10: amount-first entry with type chips; searchable category dialog with badges and exact kind filtering, archive handling retained; initial icon selection during category creation using a command-generated stable ID reused across preflight and repository write; local appearance preference remains separate from ledger, cleaned on reload if category absent. Native layered wallet illustration and direct wallet navigation in banking layout; savings badge, finite 320ms progress animation across home/planner/reports, reduced motion toggle respected. No real 3D models or donut charts yet. No Room migration or money math changes. New JVM stable ID and duplicate rejection tests written. New CI and manual device acceptance NOT RUN at commit. FR-001/004/005/006/007/009/019; SEC-01/07/14/15/16/20. Temporary debug signature may differ across versions; fictional data only. Next: verify exact 0.3.2 APK, check category creation/reopen and transfer flows on device, continue animated breakdown chart and navigation/accessibility polish.


## FP-DOC-P3-A — documentation-first checkpoint
FP-DOC-P3-A — owner requested documentation-first and defer visual redesign. Added docs/IMPLEMENTATION_BASELINE.md (all 24 FRs status), docs/FP-004_SRS.md (36 detailed requirements), docs/FP-004_DATA_CONTRACT.md (logical model/commands/invariants), tests/FP-004_ACCEPTANCE.md (35 planned acceptance cases), security/FP-004_PRIVACY_THREAT_MODEL.md (privacy and threat controls). Proposed detailed design only: all P3 tests NOT RUN, no notification permission or runtime code change; review-only initial scope, auto-add OFF, source profiles/retention/thresholds/physical schema remain open. Verified official Android NotificationListenerService and Google Play User Data policy 2026-12-15. Exact UX5-B source 3347e05b85cb9ee047aa3d4e298677120505ccd6 run 49474589575 SUCCESS; downloaded diagnostics counted 53/53 JVM, zero failures/errors/skips; artifact 16847969927 verified local CRC, APK/ZIP parity and SHA256, CI v2 Android Debug signer; no device run for this SHA. Public production remains BLOCKED. FP-UX5-C paused. Next FP-DOC-P4-A: detailed PIN/biometric, encrypted backup/restore, import/export, reset and recovery requirements; then cross-package consistency and approval. No new APK build for document-only commit. FR-008/011/012/022/023/024; NFR-004/005/006/007/010/012/013/014/018/019; SEC-01/04/06/07/08/10/16/20.


## FP-DOC-P4-A
FP-DOC-P4-A: detailed Package 4 specification, 42 requirements, 42 planned acceptance cases and 15 risk scenarios, logical auth/backup/import/reset data contract. Existing Keystore wrapping lacks user-auth binding; app lock not implemented. Proposed independent backup passphrase, authenticated encrypted portable archive, staged replace, bounded import and recoverable reset. P3 activation/grants/pending/raw/tokens excluded, no restore reactivation. Official Android biometric/Keystore/backup/SAF and OWASP MASVS/password/CSV guidance reviewed 2026-12-15. OQ-P4-01..08 unresolved: auth/recovery policy, algorithms/KDF, limits, physical schema and activation design. All new tests NOT RUN. No code/visual changes or new APK; 0.3.2-rc1-devtest unchanged. FR-010/014/015/016/019/022/023/024 + FR-008; NFR-004/005/006/007/008/009/010/012/013/014/018/019; SEC-01/02/03/04/06/07/08/09/10/16/18/19/20. Next FP-DOC-P5-A achievements, monetization/consent, performance/accessibility; P6 audit/release; final consistency and approval. FP-UX5-C remains deferred.


## FP-DOC-P5-A
FP-DOC-P5-A: 55 detailed requirements, 55 planned acceptance cases, 13 risk scenarios; FP-006 SRS, commercial options/entitlement/ad gate, quality plan and risk register. FR-017/018 and FR-007/016/019/024; NFR-001..019, SEC-04/05/06/09/11/12/13/16/18/20. Premium is NEW proposed scope only; pricing, business model, audience/regions, provider, entitlement design, benchmark hardware and limits remain open (OQ-P5-01..08). Proposed free/ad-free initial baseline, no core/security/data paywall, no financial-data targeting, consent-gated test ads, cosmetic optional rewards only. Official UMP/test ads/reward/Play billing/Macrobenchmark/accessibility/vitals references reviewed 2026-12-15. 100k target unproven; current caps need architecture review. All new tests NOT RUN. No runtime/visual changes, latest 0.3.2-rc1-devtest unchanged. Next FP-DOC-P6-A audit/release and FP-DOC-FINAL consolidation, FP-UX5-C deferred.


## FP-DOC-P6-A
FP-DOC-P6-A: 47 detailed release/assurance/operations requirements and 47 planned acceptance cases, all 20 SEC controls mapped at MASVS group level with exact MASTG selection pending. Added FP-009/010 SRS, Play readiness register, release runbook, audit plan, incident/CAPA runbook and acceptance matrix. Official Play API36 (2026-08-31), 16KB (2025-11-01), Data Safety, financial declaration, conditional personal-account closed testing (12/14), signing, staged updates and OWASP references checked 2026-12-15. No Console access or owner/account/legal/independent review approval inferred. FP-SEC-002 unresolved; production BLOCKED. All new tests NOT RUN; no runtime or visuals changed, 0.3.2-rc1-devtest unchanged. OQ-P6-01..07 open. Next FP-DOC-FINAL consolidate BRD/PRD/FR/SRS/NFR/RTM, open decisions, functional interaction contracts, core P1/P2 gaps and acceptance baseline before FP-UX5-C. FR-008/014/015/016/018/019/024, NFR-001..019, SEC-01..20.


## FP-DOC-FINAL-A
FP-DOC-FINAL-A: consolidated review baseline v0.2, 32 core requirements and C-series acceptance cases, 212 detailed requirements total, 211 unique planned tests, 24 FR/19 NFR/20 SEC maintained, 26 logical screen groups, 38 open decisions. Added FRD/SRS master, RTM_CONSOLIDATED, document index, core SRS/tests, screen contracts and open-decision register; updated BRD/PRD/TRD/NFR with actual vs proposed distinction. Corrected historic zero-initial-accounts statement: actual starter cash/card AZN and USD zero balances, no transaction fixtures. Current caps 500/2000; 100k unproven. Current same-currency transfers; FX/other proposals not accepted. No new runtime/visual code or tests, v0.3.2-rc1-devtest unchanged, production BLOCKED. Review-ready, not final owner approval. Next FP-DOC-FINAL-B consistency/traceability check and scope/decision prioritization, then implementation and FP-UX5-C after baseline review. No Play Console/account/signing actions.
