# FP-004 acceptance and verification matrix v0.1
All tests below are planned, NOT RUN. Existing 0.3.2 debug build does not implement FP-004. Use synthetic source fixtures and isolated emulator; no real notification content in GitHub/logs. For each executed case record exact build SHA, API/device, source profile/version, fixture ID, actual result, evidence, defect and retest.

| ID | Scenario | Expected result | Level |
|---|---|---|---|
| A01 | Fresh install/upgrade, no user action | Capture off; no access prompt; manual entry works | Android |
| A02 | Disclosure accept, decline, dismiss, locale change | Only affirmative current-version consent enables system flow; decline safe | UI |
| A03 | Grant/deny OS access, disconnect and reconnect | Accurate state; no ingest without effective grant; no historical backfill | Device |
| A04 | Allowed vs unknown package, source disabled during callback | Only opted-in supported source considered; other content discarded | Unit+device |
| A05 | Repeated connect/reboot with pre-existing notifications | No historical ingestion; no duplicate candidate | Device |
| A06 | OTP, private message, marketing, unsupported templates, oversized input | No sensitive raw persistence or automatic posting | Unit+security |
| A07 | AZ/RU/EN separators, ambiguous decimals, zero, negative, overflow, unsupported currency, FX | Exact minor units only when unambiguous; invalid never posts | Unit |
| A08 | Inspect prefs, DB/WAL, logs, worker args, crash artifacts | No raw content, OTP, PAN, credentials or amounts in logs | Security |
| A09 | Missing or conflicting date/direction/currency | No auto-add; safe review or ignore; no guessed currency | Unit |
| A10 | Inbox search/edit/empty/error/reload | Minimized display and correct state; manual path accessible | UI |
| A11 | Confirm valid expense with required fields; missing field and wrong wallet | One validated write, audit; invalid transaction blocked | Integration |
| A12 | Same delivery repeated; double tap; concurrent confirm | Exactly one decision and entry; restart preserves idempotency | Integration |
| A13 | Reject then receive exact repeat | No money change; sensitive candidate cleared, tombstone honored | Integration |
| A14 | Notification update, same key reused later, process restart | Distinct event handling; ambiguous update never silent auto-post | Unit+device |
| A15 | Same amount/currency two purchases; manual or scheduled possible match | Ambiguous candidates shown; no false silent merge | Unit+UI |
| A16 | Match existing entry vs confirm separate | Link no monetary write; separate confirmed write only once | Integration |
| A17 | Stale UI version and DB failure during confirm | Reload/rollback; no orphan decision or duplicate journal entry | Integration |
| A18 | Refund/correction after expense | Distinct review; no silent original deletion | Unit+UI |
| A19 | Rule with bounds, source, currency, valid/invalid references; preview | Deterministic suggestion; invalid rule rejected | Unit+UI |
| A20 | Equal priority conflicts, different priority order | Same priority conflicting targets review; reproducible ordering | Unit |
| A21 | Edit/disable/delete rule after confirmed record | No retroactive ledger rewrite; old decision version retained | Integration |
| A22 | Try enable or invoke auto-add in first release | Feature gate blocks; review path still available | Unit+integration |
| A23 | Inspect decisions and audit | Source/decision/version provenance retained without raw payload | Integration |
| A24 | Create monthly/yearly subscription with trial and timezone | One linked schedule; valid recurrence; invalid terms rejected | Unit+integration |
| A25 | Subscription occurrence linked or posted twice | Existing calendar resolution guards; one ledger entry | Integration |
| A26 | In-app reminder, OS deny/revoke, time zone change, restart | No payment; generic optional reminder; no exact-delivery guarantee | Device |
| A27 | Pause/end, price change and cadence change after resolved payment | Historic decision intact; future version or explicit pause/new plan | Integration |
| A28 | Repeated merchants and equal amounts | Suggestion only, no automatic subscription | Unit+UI |
| A29 | Local cancel/pause | No external cancellation claim; no future plan reminder | UI |
| A30 | Revoke while queue nonempty/confirmation in progress | Closed gate, no post-revoke stale write; existing committed ledger retained | Integration+device |
| A31 | Clear pending candidates and expire tombstones | Sensitive data purged, bounded tombstones; no ledger loss | Integration |
| A32 | Key invalidated, locked storage, migration unavailable, low disk | No plaintext fallback; no write; visible safe status | Security |
| A33 | Queue/cap exhaustion, notification burst | Bounded memory, no crash, no confirmed ledger deletion; manual fallback | Performance |
| A34 | AZ/RU/EN, TalkBack, 200% text, denial flow | Localized readable controls, clear decline and status | UI+device |
| A35 | Security review of notification listener, grants and logs | Only required binding and local processing; no unexpected data disclosure | Security |

## Exit gates
P3-A: A06/A07/A09/A15/A19/A20/A22/A28 pure tests PASS. P3-B: A11-A18/A21/A23/A25/A30-A33 integration cases PASS and exact v5 migration verified. P3-C: A01-A05/A08/A10/A34/A35 on actual supported API/device variants; consent and revocation independently verified. P3-D: A24-A29 plus reminder permission tests. P3-E: all applicable cases complete, source support list and known blind spots disclosed, independent privacy/security review and owner acceptance; auto-add OFF unless separately accepted. No release if high-risk findings remain.
