# FinPocket — Release gate and private UAT plan
Revision: QA-G, 2026-12-15. Draft / not release approval. Exact QA-F source 90ba4bb18e8b7bbfe04d32668de203d21a8cb9e5; development APK and independent release runs 49511681184 / 49511681097 still pending at initial inspection.

## Product boundary proposed for initial release
Offline personal bookkeeping, manual recording, currency-separated wallets, expense refunds, budgets, goals, recurring plans, manual CSV and encrypted backup. Wallets/transfers are local accounting records, not bank accounts, payment services or actual money movement. No bank listener, loans, trading, investment advice, network ad SDK, billing or cross-currency exchange in this candidate. Deferring those features, limiting ledger to 500 entries/2000 audit rows, and provisional refund/rollover semantics require explicit product-owner approval; do not call complete full original scope.

## Release gates (all unresolved unless linked exact evidence)
| Gate | Required evidence | Owner |
|---|---|---|
| G1 Candidate integrity | Exact source, JVM reports, release lint, unsigned APK/AAB, native alignment and connected Android + R8 smoke pass | Engineering/QA |
| G2 Real device | Physical API matrix, 16KB runtime, update with persistent signer, process stop, lock, restore, reset, notifications, AZ/RU/EN and accessibility | QA |
| G3 Financial integrity | Refund, schedule, ledger reconciliation, migration and restore, capacity disclosure, agreed semantics; no silent data loss | Product/QA |
| G4 Security/privacy | Independent review, dependency/network and merged manifest audit, crypto and key recovery, install warning FP-SEC-002 classified, no sensitive logs, verified retention and deletion | Security |
| G5 Private acceptance | Owner-controlled persistent UAT key, protected environment, private distribution, authorized testers, fictional data, exact validated SHA | Owner/QA |
| G6 Play | Owner account eligibility, approved store metadata, privacy policy, Data safety, Financial features, content declarations, reviewed production signing and Android App Bundle, applicable testing track | Owner/Compliance |
| G7 Launch | No critical unresolved issues, approved scope, support contact, incident response, staged rollout and stop criteria | Owner |

## Signing boundary
Games-Apk is public. GitHub Actions artifacts can be downloaded by signed-in users with repository read access. A protected signing environment controls invocation but does not make artifacts private. Do not upload owner-signed closed UAT to this repository. Use an owner-approved private repository with restricted read access or an approved local signing/private delivery process. No repository visibility changes authorized. The staged owner workflow preflight refuses public repos, non-release branch, missing warnings/distribution approvals, wrong SHA or absent successful exact release validation. The same exact private-source validation must be repeated on the approved release branch; prior public CI is not authorization. Owner configures protected environment and persistent keystore secrets privately, never in chat, commits or logs. Independent review of this workflow and a private dry run are required. Do not upload production signing keys, use temporary keys for production package, or disable Play Protect.

## Play Console preparation (checked official sources 2026-12-15)
- Data safety: required for closed/open/production tracks, even no collection; internal-only exception. Review all build variants, third-party libraries, user-selected external backup providers and notifications before declaring actual collection/sharing. Do not infer final answers from absence of INTERNET alone.
- Privacy policy: public URL in Console and link/text in app, exact controller/contact, local data handling, export disclosure, deletion/backup behavior, retention and security. No claim of certified security or irreversible erasure without proof.
- Financial features declaration: required including closed testing. Proposed category to review with owner is Other under support services for offline budget/expense tracking; do not describe local wallets or internal transfers as payment services. Actual category/legal review and owner submission remain open.
- Personal developer accounts created after 2023-11-13: at least 12 testers continuously opted into closed test for at least 14 days before applying for production access. Account type/date unknown; do not assume this requirement applies or that approval is automatic.
- 16KB native compatibility: static ELF/ZIP checks are necessary evidence but not runtime acceptance.
- Android developer identity/registration, target SDK requirements, trademark/package eligibility and region-specific policies must be rechecked at submission. No Console actions or fees authorized.
Sources:
1. https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts
2. https://support.google.com/googleplay/android-developer/answer/10787469
3. https://support.google.com/googleplay/android-developer/answer/10144311
4. https://support.google.com/googleplay/android-developer/answer/13849271
5. https://support.google.com/googleplay/android-developer/answer/14151465
6. https://developer.android.com/guide/practices/page-sizes

## Next action
Inspect QA-F exact artifacts/tests; repair demonstrated failures. Stage private workflow for review, then promote reviewed code and repeat exact release CI before any owner-signed UAT. No production or private delivery claimed. No cosmetic redesign in this batch.
