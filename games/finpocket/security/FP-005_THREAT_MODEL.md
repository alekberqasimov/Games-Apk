# FP-005 threat model v0.1
Design review only; no risk acceptance/certification. Assets: financial data, portable backup, verifier, device keys, receipts, links. Trust boundaries: platform auth callback, app session, Keystore, encrypted store, file provider, generation switch, capture.
| Risk | Initial severity | Control | Verification |
|---|---|---|---|
| Alternate UI/command bypass | High | Central session gate; no saved unlock | T08-T11 |
| PIN offline guessing | High | Salted slow verifier, protected throttling; low entropy residual | T02,T07 |
| Biometric stale callback/enrollment | High | Strong platform auth and session binding | T04-T06 |
| Key loss/envelope corruption | High | Fail closed and independent backup | T14,T27 |
| Offline backup guessing | High | Vetted KDF and separate strong passphrase | T16,T17 |
| Malicious restore | High | Authenticated archive, validate schema and links | T23,T25 |
| Interrupted activation | High | Generation switch and recovery marker | T26 |
| Plaintext temp/export/system backup | High | Encrypted staging, explicit scope/warning, extraction exclusions | T19-T22,T29 |
| Provider truncation or external copy | Medium | Readback verification, partial file disclosure | T21,T22 |
| CSV formula injection | High | Typed data and tested text handling; third-party re-save caveat | T30,T31 |
| Duplicate or wrongly mapped import | High | Stable row identity, review and atomic write | T32-T35 |
| Malicious receipt/URI | High | Selected URI, bounds and validated encrypted object | T36,T37 |
| Interrupted reset or stale worker | High | Durable marker and generation invalidation | T39-T41 |
| Restore reactivates capture | High | Exclude activation and keys, require renewed consent | T20,T28 |
| Compromised OS/unlocked device | High | Residual disclosure, minimize sensitive lifetime; no absolute protection | T08-T10,independent review |

MASVS-STORAGE/CRYPTO/AUTH/PLATFORM/PRIVACY applicable; detailed MASTG mapping pending. Android strong auth capability depends on OS/hardware; allowBackup=false not proof for all D2D implementations. SAF provider can be local or cloud; no automatic upload by FinPocket. Exported copies outside reset scope. No absolute media erasure or protection on compromised OS. Independent crypto/auth/storage/privacy review and device recovery evidence mandatory before production. Exact algorithms, KDF, activation protocol and quotas require approval. All controls untested in P4.
