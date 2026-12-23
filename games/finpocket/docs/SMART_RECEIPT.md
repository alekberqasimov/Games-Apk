# FinPocket • Receipt capture | 2026-12-23
Owner scope: 0.4.0 through 0.5.0 inclusive. Planned versions, not delivered APKs. Branch finpocket/full-dev-02-a-staged. Preserve package IDs, upgrade path, encryption, session lock, money rules and existing DEV register. No other games. No live notification access, cloud OCR, publishing or signing changes authorized.
 
## Entry gate SR-00 — OPEN
Base fa41e0f1d143aa481e7d24e063e1fd4d97f0152f (0.3.25-rc1). No runs returned for this SHA at inspection. Earlier run 49626595084 job 152835986118 passed 4096, 152835986822 failed 16384 during instrumentation (process crash). Earlier quick 49627787995 succeeded, 49627787979 returned no jobs. None proves this base. Diagnose exact crash from logs/reports, repair if reproduced, verify current base on both page sizes. Close outstanding DEV-05-A checks including measured cold start, scrolling and analytics before SR-01. Retain all independent release restrictions.
 
## Ordered acceptance register
Do not open the next implementation stage until the previous one has exact successful evidence. Partial, unknown, skipped or cancelled means OPEN. For each step record source SHA, workflow/job IDs, test counts, failure cause and retest, schemas and version in STATUS, CHANGELOG, traceability and completion runbook. DEV register remains authoritative for other features.
 
| Stage | Version | Deliverable and required acceptance | State |
| --- | --- | --- | --- |
| SR-01 | 0.4.0 | Camera and system photo picker from expense form, manual fallback. Bounded decode, EXIF rotation, deskew/contrast, bundled offline OCR behind interface. Test airplane mode first use, cancellation, denied camera, invalid/large file, rotation, low light, process recreation and lock cleanup. No ledger writes. | WAIT |
| SR-02 | 0.4.1 | AZ receipt parser with RU/EN aliases. Extract merchant, outlet, tax ID as string, local date/time, currency, total, tax included, cash/card/mixed and line quantity, unit, price and amount. Preserve source spans and uncertainty. Editable localized preview. Never infer current date, wallet or currency silently. Test comma/dot, ambiguous totals, missing dates, faded paper and OCR confusions. | WAIT |
| SR-03 | 0.4.2 | Local product-first category suggestions then merchant fallback. Explicitly remembered editable/resettable mappings scoped to profile. Unknown stays unassigned. Confirm once via existing expense validation. Test fuel vs snacks at same merchant, overrides, inactive categories, cancel, repeated taps and locked session. | WAIT |
| SR-04 | 0.4.3 | Editable item splits under one purchase. Allocate discounts and rounding deterministically in minor units. Preserve quantity precision. Block unreconciled splits, allow explicit total-only mode. Atomic save/edit/reversal, migration and rollback tests. Verify one wallet impact and exact category sums after restart. | WAIT |
| SR-05 | 0.4.4 | Offline QR decode as untrusted metadata. Never open links automatically. Match valid fiscal identifiers scoped to issuer, exclude placeholders. Flag approximate overlaps by currency, amount, time and merchant. Link existing manual or already permitted notification records without double debit. Test same-price separate purchases, retries, concurrent saves, conflicts, refunds and invalid QR. | WAIT |
| SR-06 | 0.5.0 | Monthly spend by category and merchant, price history for comparable units and currencies, fuel litres and cost. Optional encrypted receipt archive with deletion and export safeguards. Test period boundaries, edits, refunds, retention and no double count. Benchmark and complete full release checks. | WAIT |

## Data and privacy contract
Transient draft → editable review → explicit confirmation → existing encrypted ledger transaction. Store money as checked minor units, quantities as exact decimals. No raw OCR, photos, QR or transaction content in logs, backups, analytics, GitHub or external services. Private temporary URIs only. Purge on cancellation, lock, timeout, failure, save and next launch. Default archive off. No broad storage access. If a migration is needed, export schema and test upgrade without destructive fallback. Review dependencies and native binaries for both page sizes. AZ/EN/RU accessibility and small-screen checks required.
 
## Synthetic regression fixtures
- Demo Fuel, 12.500 L × 1.20 AZN = 15.00, VAT included 2.29, cash 15, card 0. Expected one cash debit 1500 qəpik, fuel 12.5 L. A second scan requires duplicate review.
- Demo Shop, food 3.40 + hygiene 4.60 − discount 0.80 = 7.20. Proportional split 3.06 and 4.14. Reject 7.21 unless reviewed. Identical amounts on distinct receipts must remain possible.
- Blank fiscal ID, QR containing an unrelated URL, faint line and two conflicting totals. No network request, no automatic save. Cancel leaves ledger unchanged.
 
## Delivery
FR-001/004/005/006/011/013/022/023/024, NFR-001/002/003/004/007/010/013/016/018, SEC-01/07/14/15/16/18/20 plus SR-00..06. Check JVM, lint, Compose, instrumentation and R8 on API 35 4096/16384, physical-device status separately. Verify manifest, signer continuity, APK integrity and ZIP byte equality, immutable published blobs and hashes. Final report includes links, tested behavior per stage, limitations, installation and phone UAT. No production release implied.

## SR-00 evidence update • 2026-12-23
Push event lookup supersedes initial empty result. Base runs 50237300296 and 50237300428 failed. Recheck 378c57c runs 51198183965 (4096 and 16384) and 51198183964 (APK) all failed compileDebugUnitTestKotlin at CalendarIndexRegressionTest.kt:35:63. After D22 authorization supply the required empty values map for the synthetic PutEntry with no custom fields and rerun unchanged assertions. Instrumentation not reached. Previous SIGSEGV evidence in android/ci/BASELINE_0325.md remains open. SR-01..06 WAIT. No verified APK.


### FinPocket SR-01 0.4.0-rc1: offline camera and photo receipt review
SR-00 baseline 867cd8d passed run 51201678072, 43 instrumentation tests each. First 4096 system error dialog (cause unknown) then unchanged pass 158157677710, 16384 passed 158146050475. Cold ms 428/450/316 and 629/557/515, analytics accessibility upper bounds 2066/2194 ms, swipe 3/43 and 3/44 janky frames. No physical/production claim. SR-01 candidate: bundled OCR, bounded image and EXIF handling, contrast, no ledger mutation, editable temporary AZ/EN/RU review. Synthetic image test pending. Camera return under lock, cancellation, real low light, deskew, device acceptance remain open. FR-001/004, SEC-01/14/16/20. SR-02..06 waiting.


### FinPocket SR-01: correct tilted scans and discard active scans on screen lock
2d9b516 quick 51208428124 passed. Artifact 17611018355 matching SHA256, CRC, APK inside ZIP identical, v2 debug signer. Add edge projection skew correction within ±10°, bounded thumbnail, flat page fallback and tilted synthetic instrumented test. Screen off cancels recognition and purges preview. FR-004 SEC-01/14/16/20. Pending dual runtime, physical camera acceptance open.


### FinPocket SR-01: record dual Android results and device acceptance boundary
8c478c6ec7c5e4ae8dce0d691773987a9a1cefe3 | CI PASS 51209511944 API 35: 45 tests each 4096 (158180999116) and 16384 (158180998507), R8 smoke passed. Synthetic TOTAL 15.00 AZN, invalid file, tilted lines, flat page. Quick 51209512132 artifact 17611004702: v0.4.0-rc1-devtest code 34, debug v2, APK SHA256 39675b7ae79d6c90edf821687dd26273d8826ce089c1da1e281a57103ffa454e, ZIP 7bfe1c25af13bc59dfbf1e9d0aa376f430945987243b9d09483a1fd469b729a3, CRC and embedded APK match. FR-004 SEC-01/14/16/20. SR-01 OPEN for device camera/picker return, cancellation, locked session, real low-light AZ recognition. No raw receipts in GitHub. SR-02..06 WAIT per sequential owner rule. No production authorization.
