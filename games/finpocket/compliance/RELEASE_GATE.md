# Release gate — BLOCKED until evidence
1. Verify source commit, dependency versions/licenses, tests and security review.
2. Compile API36 AAB and APK; inspect manifests, 16KB/native libraries, edge-to-edge, accessibility and locale coverage.
3. Test device installation, persistence, upgrades, financial calculations, permission deny/revoke, data reset and backup.
4. Use test ads until production configuration approved; verify UMP, privacy options, no ledger data in ads, non-disruptive placements.
5. Final public privacy policy, Data Safety, financial features, IARC, audience, ads, store listing and localized graphics; no fake claims.
6. Owner verifies Play account, upload key and Play App Signing; applicable closed testing and pre-launch report; submit AAB only after UAT.
7. APK and ZIP: exact local artifacts exist, CRC and embedded payload checked, signer verified, ZIP contains byte-identical APK; publish both and verify exact GitHub paths/blob hashes after ref update. Provide actual downloadable APK/ZIP, not source-only link. Keep key outside repository.
8. Record each gate PASS/FAIL/NOT RUN with evidence, time and build SHA. Any unresolved high-risk or failed gate blocks production. Google review is external; no approval guarantee.

9. Mandatory security gate: map applicable MASVS/MASTG controls; review SEC-01..20, complete security test matrix, dependency and secret scans, independent penetration review for sensitive production functionality, and record residual risks. Block on critical/high exploitable findings, data leakage, unsafe permissions or failed signature. No absolute security claim.

10. Distribution warning gate (FP-SEC-002): classify and resolve reported Play Protect/developer-verification warning before further direct public distribution; never bypass safeguards. Test-only CI output is not an approved release. Confirm owner-controlled signature and package, actual Google Play internal install and no unresolved harmful-app verdict; internal testing does not equal production approval.


## FP-DOC-P6-A
FP-DOC-P6-A: 47 detailed release/assurance/operations requirements and 47 planned acceptance cases, all 20 SEC controls mapped at MASVS group level with exact MASTG selection pending. Added FP-009/010 SRS, Play readiness register, release runbook, audit plan, incident/CAPA runbook and acceptance matrix. Official Play API36 (2026-08-31), 16KB (2025-11-01), Data Safety, financial declaration, conditional personal-account closed testing (12/14), signing, staged updates and OWASP references checked 2026-12-15. No Console access or owner/account/legal/independent review approval inferred. FP-SEC-002 unresolved; production BLOCKED. All new tests NOT RUN; no runtime or visuals changed, 0.3.2-rc1-devtest unchanged. OQ-P6-01..07 open. Next FP-DOC-FINAL consolidate BRD/PRD/FR/SRS/NFR/RTM, open decisions, functional interaction contracts, core P1/P2 gaps and acceptance baseline before FP-UX5-C. FR-008/014/015/016/018/019/024, NFR-001..019, SEC-01..20.
