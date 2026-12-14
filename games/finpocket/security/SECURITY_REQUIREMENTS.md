# Security baseline FP-SEC-001 — 2026-12-14
Mandatory for all FinPocket builds. Reference: OWASP MASVS and MASTG, Android official security guidance, GitHub Actions secure use. Risk-based applicability; not a certification. All tests OPEN unless evidence recorded. No guarantee against all malware or compromised OS.
| ID | Domain | Mandatory requirement |
|---|---|---|
| SEC-01 | STORAGE | Encrypt sensitive ledger, receipts, candidates and backups at rest. Evaluate maintained SQLCipher/Room integration and 16 KB alignment; keys generated randomly and wrapped by Android Keystore. No custom cryptography. |
| SEC-02 | CRYPTO | Use vetted authenticated encryption (AES-GCM where appropriate), unique nonces, secure RNG; separate DB and backup keys; portable backup with audited password KDF and authentication; test key loss and recovery. |
| SEC-03 | AUTH | BiometricPrompt/device credential or app PIN with salted slow verifier, rate limiting, inactivity lock; secure recovery without backdoor. Explain limits on rooted devices. |
| SEC-04 | PRIVACY | No bank credentials, card CVV, OTP, contact list or SMS. No financial records, raw notifications or sensitive identifiers in logs, analytics, ads or crash reports. |
| SEC-05 | NETWORK | No networking in core; release disallows cleartext, validates TLS and system trust, never disables certificate validation; no unnecessary endpoints or custom CAs. |
| SEC-06 | PLATFORM | Explicit exported flags, launcher only where needed; components, intents, URI grants and notification listener binding audited. No accessibility or broad storage. |
| SEC-07 | INPUT | Treat all imports, notifications, filenames, URIs and custom fields as untrusted. Bounds/schema/size validation, parameterized Room queries, path traversal/ZIP bomb protections and CSV formula injection mitigations. No executable content. |
| SEC-08 | CAPTURE | Separate consent, source allowlist, local processing, no raw payload persistence, ignore OTP/private messages, confirm uncertain candidates, dedup and reversible entries. Source alone does not prove payment. Revoke stops processing. |
| SEC-09 | UI | Mask sensitive recent-app previews and optionally screenshots on sensitive screens; test overlays/tapjacking mitigations where supported without breaking accessibility. |
| SEC-10 | BACKUP | Disable automatic cloud backup of financial records; explicit encrypted export, authenticate before restore, atomic restore, delete local data incl. caches/keys, explain exported copies. |
| SEC-11 | ADS | AdMob/UMP isolated interface; never pass amounts, merchants, receipts or user finance fields. Only approved SDKs, test IDs in development, consent and no-fill safe. |
| SEC-12 | SUPPLY CHAIN | Pin vetted dependencies, verification metadata/checksums, dependency locking where supported, SBOM, vulnerability/license/secret scan, review updates; no unofficial APKs/plugins. |
| SEC-13 | CI | Trusted GitHub runners, least privilege, SHA-pinned reviewed actions, separate untrusted PR builds from release signing, no secrets in logs/artifacts, immutable provenance and checksums. |
| SEC-14 | SIGNING | Play App Signing, owner-controlled upload key outside repo, verify certificates and APK signatures; debug/test builds distinct and never submitted as production; SHA-256 and ZIP parity. |
| SEC-15 | HARDENING | Release non-debuggable, no test endpoints or secrets, R8 shrink/obfuscate where compatible. Play Integrity evaluate only if backend/use case exists; do not claim client-side root checks are foolproof. |
| SEC-16 | TESTING | Android Lint, unit/instrumented tests, SAST/SCA, secret scan, dependency inventory; manual MASTG and sandboxed APK static/dynamic review, independent penetration review before sensitive production functionality. |
| SEC-17 | INCIDENT | Record severity and exposure, disable affected features/ads where possible, patch and retest; owner security contact and responsible disclosure; no covert remote collection. |
| SEC-18 | RELEASE | Block release on critical/high exploitable vulnerabilities, leaked secrets, failed signature, data leak, unsafe permissions or failed privacy controls. Document lower-risk exceptions and owner approval with expiry. |
| SEC-19 | OS | Minimum API26 remains a compatibility target, not a guarantee of patches. Warn on unsupported/unpatched OS where practical; test supported API levels. Compromised OS, malicious keyboard, unlocked phone, zero-days remain residual risks. |
| SEC-20 | RECOVERY | Test key invalidation, reinstall, migration, low storage, interrupted writes, restore and deletion. Never silently discard financial data. |
References: https://mas.owasp.org/MASVS/ ; https://mas.owasp.org/MASTG/ ; https://developer.android.com/privacy-and-security/security-best-practices ; https://developer.android.com/build/releases/agp-8-13-0-release-notes ; https://docs.github.com/en/actions/reference/security/secure-use .
