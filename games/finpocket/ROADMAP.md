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


## Package 2 verified storage and integrated D3–D5 candidate
Package 2 D2-R1 VERIFIED storage gate at exact source 8a4dfa3dd66dcc277abb202e9c5bcbdeafe9e546, run 49300148871/job 151695061862 SUCCESS. Downloaded diagnostics 16759464522 CRC and XML verified: 46/46 JVM, 28/28 Android, including 5/5 ScheduleStorageTest; zero errors/failures/skips. API35 x86_64, 4096-byte page size. Room v5 schema (14 entities) generated SHA256 b3812060e80dda483bd1c5cb02f56e692ce47e19763b0ce54c1d00859ba3d4d7; exact Git blob 3714b9cb993c28e169e9d29c7cf278abed20a43a archived in integrated branch and fetched back with matching SHA. D3-D5 large UI batch source 3280866d8b283a50cd13ebaea05648a415361b76 on finpocket/fp-003c-ui; CI run 49304491105 in progress at inspection. Calendar/month/day, schedule form and manual post/match/skip, due/conflict in-app signals, analytics day/week/month/year, exact currency/category filters, bars and known-schedule forecast, session and typed-field integration; 61 new localized keys each EN/AZ/RU checked present. Three new JVM plus two Compose UI cases NOT RUN at inspection. The integrated branch is not merged; main still Package 1 P3-R1 verified runtime. Next inspect integrated run, exact reports and schema, fix real failures, then promote tested code only. OS reminders, audited corrections, physical-device/16KB runtime, real process kill, privacy/security and owner-controlled signing remain separate gates. No new installable APK.
