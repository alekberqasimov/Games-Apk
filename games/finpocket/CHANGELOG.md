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
