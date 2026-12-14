# Release gate — BLOCKED until evidence
1. Verify source commit, dependency versions/licenses, tests and security review.
2. Compile API36 AAB and APK; inspect manifests, 16KB/native libraries, edge-to-edge, accessibility and locale coverage.
3. Test device installation, persistence, upgrades, financial calculations, permission deny/revoke, data reset and backup.
4. Use test ads until production configuration approved; verify UMP, privacy options, no ledger data in ads, non-disruptive placements.
5. Final public privacy policy, Data Safety, financial features, IARC, audience, ads, store listing and localized graphics; no fake claims.
6. Owner verifies Play account, upload key and Play App Signing; applicable closed testing and pre-launch report; submit AAB only after UAT.
7. APK and ZIP: exact local artifacts exist, CRC and embedded payload checked, signer verified, ZIP contains byte-identical APK; publish both and verify exact GitHub paths/blob hashes after ref update. Provide actual downloadable APK/ZIP, not source-only link. Keep key outside repository.
8. Record each gate PASS/FAIL/NOT RUN with evidence, time and build SHA. Any unresolved high-risk or failed gate blocks production. Google review is external; no approval guarantee.
