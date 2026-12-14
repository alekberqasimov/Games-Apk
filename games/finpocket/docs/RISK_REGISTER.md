# Risk register
| ID | Risk | P/I | Mitigation | Owner |
|---|---|---|---|---|
| R01 | Store rejection | M/H | Policy matrix and release gate | Compliance |
| R02 | Notification access excessive | H/H | Separate disclosure, allowlist, no raw storage, feature flag/manual fallback | Engineering |
| R03 | Missed/duplicate expenses | H/H | Review by default, fingerprints, ambiguity queue, undo, device fixtures | QA |
| R04 | Incorrect balance/currency | M/H | Integer arithmetic, atomic transfers, per-currency aggregation, test vectors | Engineering |
| R05 | Data loss or disclosure | M/H | Migrations, encrypted backup, Keystore, no logs/ads payload | Engineering |
| R06 | Invalid ad traffic / consent | M/H | Test IDs, UMP, no forced clicks, isolated adapter | Compliance |
| R07 | Build/signing unavailable | H/H | SDK36 CI, owner-controlled keys, integrity checks | Engineering |
| R08 | Translation defects | M/M | Resource parity, native-language review | QA |
| R09 | Brand conflict | M/M | Check trademark/store/package before publishing | Owner |
| R10 | Low retention/revenue | M/M | Validate activation, useful reminders, minimal ads | Product |
| R11 | Public repository leaks | M/H | No credentials, real notifications or personal records | All |
No residual risk accepted without evidence.
