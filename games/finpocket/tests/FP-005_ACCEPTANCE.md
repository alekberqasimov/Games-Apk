# FP-005 acceptance matrix v0.1
All planned NOT RUN. Synthetic records and isolated emulator/authorized devices only. Record exact source SHA, API/device, fixture, actual result, evidence and retest.
| ID | Requirement | Expected test |
|---|---|---|
| T01 | FP5-001 | Fresh install/upgrade, declined setup: policy explicit; existing enabled lock retained. |
| T02 | FP5-002 | Reject mismatches and short PIN; inspect verifier and logs. |
| T03 | FP5-003 | Unauthorized changes rejected; old sessions invalidated. |
| T04 | FP5-004 | Test availability and real prompt on supported API levels. |
| T05 | FP5-005 | API26/28/29/30/35/36 paths tested without unsupported combination crash. |
| T06 | FP5-006 | Cancel/re-enroll/lockout; no unauthorized unlock or lost records. |
| T07 | FP5-007 | Failure burst, restart, clock change, reboot: delay retained or conservatively reapplied. |
| T08 | FP5-008 | Rotation/background/timeout/relaunch: no exposure before authorization. |
| T09 | FP5-009 | Inspect state, direct intents and back stack; no bypass. |
| T10 | FP5-010 | Invoke commands and screens with stale token: denied. |
| T11 | FP5-011 | Race incoming notification with lock; no stale capture/post. |
| T12 | FP5-012 | Race lock and import/restore/export; no post-lock unauthorized commit. |
| T13 | FP5-013 | No master code; recovery reset cannot read/export existing records. |
| T14 | FP5-014 | Corrupt envelope/remove key; existing data preserved and recovery required. |
| T15 | FP5-015 | Cancel or fail auth: no export. |
| T16 | FP5-016 | Mismatch/weak password/cancel; no secret logs. |
| T17 | FP5-017 | Known fixtures, tampered tag/header, repeated backup and bounded KDF. |
| T18 | FP5-018 | Concurrent write during backup: consistent totals and links. |
| T19 | FP5-019 | Roundtrip preserves balances and links; excluded fields absent. |
| T20 | FP5-020 | Inspect payload; restore never enables capture or rules. |
| T21 | FP5-021 | Inspect cache/URI permissions and cancelled selection. |
| T22 | FP5-022 | Low disk, short write, inaccessible readback: no false success. |
| T23 | FP5-023 | Wrong passphrase/truncation/tamper/future schema: original intact. |
| T24 | FP5-024 | Cancel replace; existing records unchanged. |
| T25 | FP5-025 | Reject duplicate IDs, broken links, overflow or absent required data. |
| T26 | FP5-026 | Fault injection at each durable switch/cleanup step. |
| T27 | FP5-027 | Different device and PIN; fresh keys, exact ledger. |
| T28 | FP5-028 | Restore with enabled source metadata: no automatic grant or replay. |
| T29 | FP5-029 | Date/account/currency selection and cancel; exact requested rows. |
| T30 | FP5-030 | Quotes/separators/formula-like/fullwidth text and legitimate values. |
| T31 | FP5-031 | Huge fields/rows, invalid encoding, bogus MIME rejected safely. |
| T32 | FP5-032 | Ambiguous date/decimal/unknown targets: user review, no guessed values. |
| T33 | FP5-033 | Reimport same file, changed mapping, two same-value purchases. |
| T34 | FP5-034 | Mixed valid/invalid rows, overflow or failed commit: no partial unintended write. |
| T35 | FP5-035 | Undo after later edits or goal/calendar links: no blanket deletion. |
| T36 | FP5-036 | Spoofed MIME, huge image, malformed file/path traversal rejected. |
| T37 | FP5-037 | Failure during attach/delete or revoked URI: consistent recovery. |
| T38 | FP5-038 | Verify notices match actual behavior and limits. |
| T39 | FP5-039 | Cancel/incorrect auth/recovery reset: no unauthorized read or deletion. |
| T40 | FP5-040 | Interrupt each cleanup step and race incoming capture; resume cleanup. |
| T41 | FP5-041 | Reopen/reinstall/device transfer: no old local records or capture activation. |
| T42 | FP5-042 | TalkBack, 200% text, narrow screen and three locales. |

## Exit gates
P4-A pure contracts T02/T07/T16/T17/T23/T30-T33. P4-B auth/key T01-T14, supported-device tests. P4-C T15-T28, crash injection and cross-device. P4-D T29-T41, import/receipt/reset. P4-E T42 and cross-package consent, privacy, independent security review. Verify extraction exclusions across API/OEM, logs/cache/temp, actual key invalidation. Map ST01/ST02/ST04/ST05/ST08 and applicable MASVS/MASTG evidence. No earlier APK implies acceptance. High/critical issues block release.
