# Security verification evidence
Status: NOT RUN for all. Record build SHA, tool/version, device/API, date, result, evidence and remediation. Map detailed applicable MASVS controls and MASTG tests before production; document N/A with reason.
| Test | IDs | Evidence required |
|---|---|---|
| ST01 | SEC01-04,10 | Inspect app files, DB/WAL/temp/receipts/logs/backup; verify encrypted storage and no plaintext secrets; restore with wrong password fails |
| ST02 | SEC02,03,20 | PIN retry, biometric enrollment changes, lock/background, invalidated key, migration and recovery |
| ST03 | SEC05,11 | Inspect network in authorized test environment; deny cleartext and invalid TLS; no financial payloads; offline and no consent |
| ST04 | SEC06,08,09 | Manifest audit, unauthorized intents/URI grants, malicious notification fixtures, revoke, overlays and accessibility |
| ST05 | SEC07,20 | Malformed/oversized CSV, backup, attachment and custom field inputs; no crashes, injection or corrupt ledger |
| ST06 | SEC12,13 | SBOM, dependency and secret scans, reviewed action SHA, build provenance, no release secrets in PR context |
| ST07 | SEC14,15 | Verify signed APK/AAB, SHA-256, ZIP parity, release non-debuggable, R8 smoke test, tampered APK cannot update genuine install |
| ST08 | SEC16,18,19 | Static/dynamic review in isolated emulator, current Play Protect checks, independent penetration review, supported-device tests |
| ST09 | SEC17 | Incident response exercise and patch/rollback procedures |
Scanners are supporting evidence, not proof of absence of malware. No real personal data in fixtures or external scan uploads. No production release without documented gate and review.


## FP-DOC-P4-A
FP-DOC-P4-A: detailed Package 4 specification, 42 requirements, 42 planned acceptance cases and 15 risk scenarios, logical auth/backup/import/reset data contract. Existing Keystore wrapping lacks user-auth binding; app lock not implemented. Proposed independent backup passphrase, authenticated encrypted portable archive, staged replace, bounded import and recoverable reset. P3 activation/grants/pending/raw/tokens excluded, no restore reactivation. Official Android biometric/Keystore/backup/SAF and OWASP MASVS/password/CSV guidance reviewed 2026-12-15. OQ-P4-01..08 unresolved: auth/recovery policy, algorithms/KDF, limits, physical schema and activation design. All new tests NOT RUN. No code/visual changes or new APK; 0.3.2-rc1-devtest unchanged. FR-010/014/015/016/019/022/023/024 + FR-008; NFR-004/005/006/007/008/009/010/012/013/014/018/019; SEC-01/02/03/04/06/07/08/09/10/16/18/19/20. Next FP-DOC-P5-A achievements, monetization/consent, performance/accessibility; P6 audit/release; final consistency and approval. FP-UX5-C remains deferred.


## FP-DOC-P5-A
FP-DOC-P5-A: 55 detailed requirements, 55 planned acceptance cases, 13 risk scenarios; FP-006 SRS, commercial options/entitlement/ad gate, quality plan and risk register. FR-017/018 and FR-007/016/019/024; NFR-001..019, SEC-04/05/06/09/11/12/13/16/18/20. Premium is NEW proposed scope only; pricing, business model, audience/regions, provider, entitlement design, benchmark hardware and limits remain open (OQ-P5-01..08). Proposed free/ad-free initial baseline, no core/security/data paywall, no financial-data targeting, consent-gated test ads, cosmetic optional rewards only. Official UMP/test ads/reward/Play billing/Macrobenchmark/accessibility/vitals references reviewed 2026-12-15. 100k target unproven; current caps need architecture review. All new tests NOT RUN. No runtime/visual changes, latest 0.3.2-rc1-devtest unchanged. Next FP-DOC-P6-A audit/release and FP-DOC-FINAL consolidation, FP-UX5-C deferred.


## FP-DOC-P6-A
FP-DOC-P6-A: 47 detailed release/assurance/operations requirements and 47 planned acceptance cases, all 20 SEC controls mapped at MASVS group level with exact MASTG selection pending. Added FP-009/010 SRS, Play readiness register, release runbook, audit plan, incident/CAPA runbook and acceptance matrix. Official Play API36 (2026-08-31), 16KB (2025-11-01), Data Safety, financial declaration, conditional personal-account closed testing (12/14), signing, staged updates and OWASP references checked 2026-12-15. No Console access or owner/account/legal/independent review approval inferred. FP-SEC-002 unresolved; production BLOCKED. All new tests NOT RUN; no runtime or visuals changed, 0.3.2-rc1-devtest unchanged. OQ-P6-01..07 open. Next FP-DOC-FINAL consolidate BRD/PRD/FR/SRS/NFR/RTM, open decisions, functional interaction contracts, core P1/P2 gaps and acceptance baseline before FP-UX5-C. FR-008/014/015/016/018/019/024, NFR-001..019, SEC-01..20.
