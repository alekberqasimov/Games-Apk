# Core acceptance matrix v0.1
All C-series NOT RUN. Historic 49 JVM + 30 Android for 3280866d... and 53 JVM on 3347e05b... are evidence only for their exact scope/build. Synthetic data, exact SHA, API/device, result, evidence and retest mandatory.
| ID | Requirement | Expected |
|---|---|---|
| C001 | FPC-001 | All values reconcile to ledger for selected period and currency; no cross-currency total. |
| C002 | FPC-002 | All four layouts access each functional route, no ledger mutation. |
| C003 | FPC-003 | Referenced or reserved wallet cannot be deleted; transfers preserve balance. |
| C004 | FPC-004 | Opening balance changes wallet balance without falsely counted ordinary income. |
| C005 | FPC-005 | Invalid amount/currency/field blocked; commit and audit atomic. |
| C006 | FPC-006 | Reconcile both wallets and net; reject same wallet, unsupported conversion. |
| C007 | FPC-007 | Current UI rejects unsupported cross-currency transfer rather than guessing FX. |
| C008 | FPC-008 | Historical audit retained; linked operations follow explicit correction path. |
| C009 | FPC-009 | Original and corrections reconcile; no silent double refund or history rewrite. |
| C010 | FPC-010 | Exact subset, stable order, no missing/duplicated rows across pages. |
| C011 | FPC-011 | Archive does not erase historical labels or values; invalid hierarchy rejected. |
| C012 | FPC-012 | No orphaned fields, budgets, plans or transactions; unsafe reassignment blocked. |
| C013 | FPC-013 | Icon persists across rename/restart; appearance never changes ledger. |
| C014 | FPC-014 | Required missing/invalid values fail; archived definition retains historical display. |
| C015 | FPC-015 | Unsupported type cannot silently truncate or coerce; receipt links follow P4. |
| C016 | FPC-016 | Exact period and currency totals; overspend not hidden. |
| C017 | FPC-017 | Boundary, refund, edit and rollover tests; no duplicate alerts; no automatic money movement. |
| C018 | FPC-018 | Exact integer rounding and final remainder; completed/overdue states correct. |
| C019 | FPC-019 | Atomic linkage and reconciliation; reserved accounts guarded. |
| C020 | FPC-020 | History retained, no orphan links or silent balance change. |
| C021 | FPC-021 | Boundary and locale tests; unlike currencies never summed. |
| C022 | FPC-022 | Separate actual/planned, no double count of resolved plan. |
| C023 | FPC-023 | Month end, leap year, DST and time zone rules tested. |
| C024 | FPC-024 | Repeated confirmation and restart never duplicate entry. |
| C025 | FPC-025 | No mutation of already resolved historical schedule. |
| C026 | FPC-026 | Grant/deny/revoke, reboot, timezone and stale worker tested. |
| C027 | FPC-027 | Switch every setting and reconcile amounts/records. |
| C028 | FPC-028 | Fresh install matches approved defaults and allows safe account setup. |
| C029 | FPC-029 | Create/edit/delete/correction events reconcile; no audit mutation. |
| C030 | FPC-030 | 100k synthetic records, exact aggregate and link checks, measured latency. |
| C031 | FPC-031 | Failure tests preserve files and require explicit P4 recovery/reset. |
| C032 | FPC-032 | AZ/RU/EN, TalkBack, 200% font, screen rotation and failure cases. |
