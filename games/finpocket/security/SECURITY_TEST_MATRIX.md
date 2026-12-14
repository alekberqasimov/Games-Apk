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
