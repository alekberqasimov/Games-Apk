# FP-005 / Package 4 — Detailed SRS v0.1
2026-12-15 | Proposed detailed baseline; not implemented or accepted.
Parents: FR-010/014/015/016/019/022/023/024 and FR-008 integration; NFR-004/005/006/007/008/009/010/012/013/014/018/019; SEC-01/02/03/04/06/07/08/09/10/16/18/19/20.

## Baseline
Runtime source 3347e05b85cb9ee047aa3d4e298677120505ccd6 uses Room v5 and SQLCipher. LedgerKeyVault wraps a random 32-byte DB secret with Android Keystore AES-GCM and AtomicFile. Existing inconsistent DB/envelope/alias fails closed. Current wrapping key does not require user authentication: encryption at rest is not an app lock or proof of user-authenticated key use. Manifest disables backup and cleartext; device-to-device extraction exclusions require separate verification. No PIN, portable backup, CSV or receipt acceptance. Preserve existing ledger and package identity. No runtime or visual changes here.

## Journeys
A. Settings > security > explicit lock setup > confirm PIN > optional strong biometric > reopen and authorize.
B. Settings > backup > fresh authorization > scope > independent passphrase > file picker > verified encrypted output.
C. Settings/recovery > select file > authenticate/decrypt into private encrypted staging > validate and preview > explicit replace > durable activation > reauthenticate and review permissions.
D. Journal > CSV import > select file > map/validate/dedup > confirm batch > audit.
E. Privacy > reset > scope and external copy warning > authorization/explicit recovery confirmation > durable cleanup > empty onboarding.
No bank connection, cloud account or automatic upload.

## Requirements
All are proposed details under existing scope; all acceptance tests NOT RUN.
| Detail | FR parent | Requirement | Acceptance |
|---|---|---|---|
| FP5-001 | FR-016 | App lock optional by explicit setup; no silent downgrade after enablement. | T01 |
| FP5-002 | FR-016 | Create/confirm PIN using salted slow verifier, no plaintext storage/logging; proposed minimum six digits. | T02 |
| FP5-003 | FR-016 | Change PIN, disable lock or add authenticator only after fresh configured authorization. | T03 |
| FP5-004 | FR-016 | Use system BiometricPrompt, strong biometric when supported; no biometric template collection. | T04 |
| FP5-005 | FR-016 | Check authenticator combinations by OS; explicit configured PIN fallback, no fabricated success. | T05 |
| FP5-006 | FR-016 | Biometric cancel, timeout, lockout or enrollment change keeps lock active. | T06 |
| FP5-007 | FR-016 | Durable bounded PIN attempt throttling; monotonic elapsed time and conservative reboot recovery; no auto-wipe. | T07 |
| FP5-008 | FR-016 | Lock on process start and configured inactivity/background interval; mask sensitive content immediately on background. | T08 |
| FP5-009 | FR-016 | No unlocked session or finance snapshot in Bundle, saved state, preferences or notification. | T09 |
| FP5-010 | FR-016/024 | Central session gate for sensitive reads/writes and file operations; stale callbacks rejected. | T10 |
| FP5-011 | FR-016/008 | When locked, suspend capture and discard transient inputs; no replay on unlock. | T11 |
| FP5-012 | FR-016 | Lock/revoke invalidates jobs and staged outputs; commit boundary serializes generation check. | T12 |
| FP5-013 | FR-016 | Forgot PIN: configured recovery authenticator only, or explicitly destructive reset and separate backup. | T13 |
| FP5-014 | FR-016 | Key loss or DB/envelope inconsistency fails closed; no silent regeneration. | T14 |
| FP5-015 | FR-015 | Backup only upon explicit request and fresh authorization when lock enabled; no automatic upload by app. | T15 |
| FP5-016 | FR-015 | Independent backup passphrase, not PIN or DB key; confirmation and no password reset promise. | T16 |
| FP5-017 | FR-015 | Reviewed password KDF and authenticated encryption, versioned bounded parameters, fresh salts/nonces, authenticated metadata. | T17 |
| FP5-018 | FR-015 | Coherent logical snapshot at one revision, stable IDs, schema and record counts; no live SQLite/WAL copy. | T18 |
| FP5-019 | FR-015 | Backup ledger, accounts, categories, fields, audit, goals, plans; optional appearance/receipts. | T19 |
| FP5-020 | FR-015/024 | Exclude device keys, PIN, raw/pending capture, grant/consent activation, dedup secrets; rules only disabled if included. | T20 |
| FP5-021 | FR-015 | Use system document picker and encrypted output only; no shared plaintext temporary backup. | T21 |
| FP5-022 | FR-015 | Report verified export only after successful authenticated readback; provider partial writes disclosed. | T22 |
| FP5-023 | FR-015 | Authenticate entire archive and validate supported schema before active mutation. | T23 |
| FP5-024 | FR-015 | Preview date range, currencies, counts and scope; explicit replace-only default, no silent merge. | T24 |
| FP5-025 | FR-015 | Private encrypted staging validates all references, historical links, arithmetic and required attachments. | T25 |
| FP5-026 | FR-015 | Crash-safe generation activation; old or new complete state only, never mixed. | T26 |
| FP5-027 | FR-015 | Cross-device restore generates fresh local keys, excludes device sessions and auth material. | T27 |
| FP5-028 | FR-015/016 | Restore leaves capture/auto-add/OS reminder activation off; destination lock policy retained or set up. | T28 |
| FP5-029 | FR-014 | CSV export explicit scope and plaintext warning; audit/raw notification excluded by default. | T29 |
| FP5-030 | FR-014 | Versioned UTF-8 columns, ISO dates, explicit currency, minor units; spreadsheet text neutralization. | T30 |
| FP5-031 | FR-014 | CSV picked URI only, bounded parse, MIME/name untrusted; never execute formulas. | T31 |
| FP5-032 | FR-014 | Preview mapping, delimiter/locale confirmation, row errors and eligible wallet/category. | T32 |
| FP5-033 | FR-014/023 | Stable batch and row identity; exact repeats idempotent, similar amount review-only. | T33 |
| FP5-034 | FR-014 | Validate selected rows and atomically commit bounded batch through existing journal rules. | T34 |
| FP5-035 | FR-014/022 | Record import batch and entry provenance; audited correction respects later edits and links. | T35 |
| FP5-036 | FR-010/014 | Receipt import uses selected URI, allowlisted formats, sniffing and bounds, generated encrypted filename. | T36 |
| FP5-037 | FR-010/014 | Explicit receipt link/delete, no dangling attachment, no automatic OCR or upload. | T37 |
| FP5-038 | FR-016 | Privacy screen explains local data, auth, consent, backup, export and external copies. | T38 |
| FP5-039 | FR-016/024 | Reset explicit scope and irreversible warning, fresh auth if available; separate destructive recovery flow. | T39 |
| FP5-040 | FR-016/024 | Durable reset marker before deletion; close capture, invalidate jobs, delete DB/WAL/staged files/keys/attachments/prefs/cache. | T40 |
| FP5-041 | FR-016 | After reset no automatic import/restore or stale worker resurrection; external copies unaffected. | T41 |
| FP5-042 | FR-019 | AZ/RU/EN, accessible semantics, 48dp controls, large text and clear errors throughout. | T42 |

## Open decisions
- OQ-P4-01: lock default optional vs enforced; proposed immediate mask and 30s grace, configurable immediate/30s/1m/5m. Sensitive operations fresh auth regardless.
- OQ-P4-02: PIN length and KDF parameters, retry policy. Proposed five failures then 30s delay, exponential cap 15min, no auto-wipe. Low entropy PIN not sole offline protection; favor platform strong auth. Benchmark reviewed KDF on supported devices.
- OQ-P4-03: recovery only previously configured permitted authenticator, otherwise destructive reset plus independent backup. Device credential not implicit fallback; API26-29 compatibility required.
- OQ-P4-04: vetted authenticated container and KDF implementation, versioning and bounded parameters; Argon2id preferred if approved library fits, or reviewed PBKDF2-HMAC-SHA256 profile. No custom primitive; backup passphrase separate from PIN/DB secret.
- OQ-P4-05: inclusion policy, retained generation, portable appearance/receipts, accepted P3 provenance, optional disabled rules.
- OQ-P4-06: CSV and receipt bounds (proposed 10MiB file, 500 rows, 4KiB text field, 10MiB receipt); respect existing domain caps; NFR-007 100k rows not established.
- OQ-P4-07: exact crash-safe generation protocol, aliases, marker durability and schema migration.
- OQ-P4-08: supported receipt formats, redaction/export scope and recovery UX.
No owner approval inferred. All numerical limits and dependency choices provisional.

## Implementation sequence
P4-A pure format/auth/import contracts. P4-B platform auth gate and key lifecycle. P4-C authenticated export and staged restore; fault injection and cross-device. P4-D CSV/receipt/reset. P4-E cross-package privacy/recovery and independent review. All applicable acceptance evidence required before production.

## References reviewed 2026-12-15
- https://developer.android.com/identity/sign-in/biometric-auth
- https://developer.android.com/reference/androidx/biometric/BiometricPrompt.PromptInfo.Builder
- https://developer.android.com/privacy-and-security/keystore
- https://developer.android.com/identity/data/autobackup
- https://developer.android.com/training/data-storage/shared/documents-files
- https://mas.owasp.org/MASVS/
- https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html
- https://owasp.org/www-community/attacks/CSV_Injection
Guidance, not certification. CSV safety cannot be guaranteed after third-party re-save. Reverify at implementation/release.
