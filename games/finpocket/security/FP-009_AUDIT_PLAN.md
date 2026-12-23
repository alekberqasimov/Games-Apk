# Security audit plan v0.1
Design mapping only. All integrated ST01-ST09 and new P6 cases NOT RUN. Prior static/debug evidence is partial, not an audit pass. OWASP MASVS control groups mapped as applicable orientation; exact numbered MASVS/MASTG tests, revision and evidence selected by assessor before execution. Governance controls not falsely represented as MASVS controls.

| SEC | MASVS group (orientation) | Planned evidence | Focus |
|---|---|---|---|
| SEC-01 | STORAGE, CRYPTO | ST01; P4 T14-T28 | Encrypted DB/files and key lifecycle |
| SEC-02 | CRYPTO | ST01/ST02; P4 T16-T17 | Authenticated crypto/KDF, key separation |
| SEC-03 | AUTH | ST02; P4 T01-T14 | PIN/strong biometric, retry, lock |
| SEC-04 | PRIVACY, STORAGE | ST01/ST03/ST04; P3 A08 | No secret or financial disclosure |
| SEC-05 | NETWORK | ST03 | Actual TLS/network and offline checks |
| SEC-06 | PLATFORM | ST04 | Manifest/intent/URI permission review |
| SEC-07 | CODE, PLATFORM | ST05; P3 A06/A07; P4 T29-T37 | Bounds, validation and hostile input |
| SEC-08 | PRIVACY, PLATFORM | ST04; P3 A01-A35 | Capture consent and dedup |
| SEC-09 | PLATFORM, AUTH | ST04; P4 T08-T10 | Masking and overlay/accessibility |
| SEC-10 | STORAGE, PRIVACY | ST01/ST05; P4 T15-T41 | Backup, deletion and recovery |
| SEC-11 | PRIVACY, NETWORK | ST03; P5 ad cases | SDK isolation and consent |
| SEC-12 | CODE | ST06 | SBOM, license and vulnerability checks |
| SEC-13 | CODE, RESILIENCE | ST06/ST07 | CI trust and signer isolation |
| SEC-14 | RESILIENCE | ST07 | Certificates, APK/AAB provenance |
| SEC-15 | RESILIENCE, CODE | ST07/ST08 | Non-debuggable R8 and tamper review |
| SEC-16 | All applicable groups | ST01-ST08 | Exact evidence, independent review |
| SEC-17 | Project governance (supporting) | ST09 | Incident exercise/CAPA |
| SEC-18 | Project governance (supporting) | ST08 | Blockers and exceptions |
| SEC-19 | PLATFORM, RESILIENCE | ST08 | OS compatibility and residual threats |
| SEC-20 | STORAGE, CRYPTO, AUTH | ST01/ST02/ST05; P4 recovery cases | Recovery, interrupted writes and migration |

## Assessment protocol
Authorized isolated emulator/physical device, synthetic data and exact signed candidate. Agree scope and threat model, versions and applicability. Review static source and dependencies, merged manifest, runtime storage/network, crypto/auth, platform boundaries, input and recovery, release hardening. Record precise tool/test versions, evidence IDs, reproducible findings and negative cases. Independent review for sensitive production functionality. No external scan uploads containing user records or secrets. Separate finding severity from confidence and applicability; no certification or virus-free guarantee. Critical/high exploitable findings, data leaks, failed signing, unsafe permissions and failed privacy controls block production. Lower-risk exception requires owner rationale, expiry, mitigation and retest. Verify remediation on new SHA; prior pass not transferable without impact review.
