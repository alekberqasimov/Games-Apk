# FP-004 — Logical data and command contract v0.1
Proposed, no database change. Physical Room entities/SQL/indexes to be reviewed before implementation; v5 migration must retain ledger, budget, goal and calendar history. Existing local-only architecture, integer minor units and optimistic snapshot/transaction boundary are mandatory.

## Logical model
| Entity | Required logical fields | Constraints and privacy |
|---|---|---|
| CaptureConsent | disclosureVersion, consentAt, revokedAt nullable, enabled, generation | Local consent only, grant queried from OS; generation monotonic. Never grants OS access itself. |
| SourceProfile | profileId, packageName, parserVersion, enabled, supportedDirections, enabledAt | Explicit selected profile, no source inventory persistence; versioned parser. |
| CaptureCandidate | id, sourceProfileId, deliveryToken, amountMinor, currency, direction, observedAt, transactionDate nullable, merchantHint nullable, confidenceReason, state, version | Opaque ID, bounded validated fields; normalized data encrypted; no raw text, PAN, OTP, account numbers. Missing amount/currency not eligible for posting. |
| CandidateDecision | candidateId, decision, decisionAt, journalEntryId nullable, ruleId/version nullable | One terminal decision per candidate; non-null journal link unique within capture decisions; existing scheduled links can coexist only via approved explicit matching, not duplicate posting. |
| DedupTombstone | keyedToken, expiresAt | No raw text or reversible payload; scope/profile version; bounded retention; key distinct from backup credentials. |
| AutomationRule | ruleId, version, enabled, priority, sourceProfileId, direction, merchantPattern nullable, currency nullable, minMinor/maxMinor nullable, accountId, categoryId, action | Exact normalized matching only initially; bounded values, min<=max, target references validated; auto-add action gated. |
| SubscriptionPlan | subscriptionId, label, linkedScheduleId, effectiveVersion, trialEnd nullable, state, reminderLead | Owns local metadata, reuses calendar payment and resolution identity; no external contract certainty. |
| SubscriptionVersion | subscriptionId, version, effectiveFrom, priorScheduleId nullable, newScheduleId | Immutable versions; no overlapping active schedule windows; prior resolutions retained. |

Data references must not assume all imported or manual entries have merchant/time metadata. Do not add personal values to preferences. Pending raw notification bytes exist in bounded transient process memory only, discarded at parse completion/cancel/failure. Consent and appearance metadata separately classified; export/restore policy decided in Package 4. Default backup excludes pending capture candidates, source grants, dedup tokens and rule activation. Restore must never reenable capture or replay notifications.

## Candidate lifecycle
REVIEW_REQUIRED -> CONFIRMED_NEW | MATCHED_EXISTING | REJECTED | EXPIRED.
Any pending candidate can be edited only under an expected version, preserving source/identity evidence and marking user overrides. Terminal decisions immutable; correction must be a separate audited command, never overwrite original decision. No automatic transitions to CONFIRMED_NEW in review-only release. Exact repeat of terminal delivery returns existing outcome, not another entry. Malformed/ignored source never creates financial state.

## Commands
| Command | Preconditions | Result |
|---|---|---|
| SetConsent(version,enabled) | explicit user action, supported version | generation advanced; no permission escalation |
| SetSourceEnabled(profile,enabled) | consent current, profile supported | effective capture eligibility recomputed |
| IngestNormalized(candidate,generation) | current consent/grant/source, valid normalized values, bounded queue | create review or return existing; stale generation discarded |
| EditCandidate(id,expectedVersion,changes) | pending and valid | version increment, user-overridden flags |
| ConfirmNew(id,expectedVersion,entry,fields,confirmSeparate) | pending, eligible target, valid required fields, duplicate review complete | existing journal command + audit + candidate link in one transaction |
| MatchExisting(id,expectedVersion,entryId) | pending, eligible existing entry, explicit user confirmation | link and audit evidence; no new money |
| Reject(id,expectedVersion) | pending | terminal decision; minimize content and tombstone |
| RevokeAndClear(scope) | explicit action | gate closes before clearing queue; preserve confirmed ledger |
| PutRule(rule,expectedVersion) | valid references and bounds | new immutable rule version |
| EvaluateRules(candidate) | pure and deterministic | suggestion or conflict; no persistence |
| PutSubscription(plan,expectedVersion) | recurrence and account/category validation | metadata and calendar schedule atomically linked |
| PauseSubscription(id,expectedVersion) | active | disable future planned occurrences; retain decisions |
| ReviseSubscription(id,expectedVersion,effectiveFrom,terms) | future boundary and non-overlap | retire old future schedule and add linked version; implementation gate |

## Invariants
1. One candidate cannot create two ledger entries, even if callback, user confirmation or process restart repeats.
2. One journal entry can resolve a capture candidate and a calendar occurrence only via explicit compatibility validation. No second monetary write.
3. Source tokens are keyed, not a raw notification archive. Collision or token uncertainty does not authorize silent loss or duplicate posting.
4. User cannot bypass ledger account/currency/category/custom-field/reserve/link rules through capture or rules.
5. Revocation and posting must share generation/version validation under serialized write boundary. A write committed before revocation remains a historical record; after revocation stale automation is blocked.
6. Rules do not read external data or modify past entries. No fuzzy match authorizes auto-add.
7. Subscription totals use existing ledger actuals and unresolved calendar plans; no mixing currencies or double-counting recurring expenses.
8. Error codes are non-sensitive; all candidate amounts/merchant hints stay in encrypted store only.

## Proposed module boundaries
capture/domain (pure parsing, normalization, dedup and rule ranking), capture/platform (Android listener adapter and permission status), capture/storage (Room commands and retention), capture/review (functional screen/state, no visual kit commitment), subscriptions/domain (plan metadata/versioning), calendar bridge (existing commands), shared security (key and lock/consent checks). No extra network or bank API.

## Open decisions
OQ-P3-01 source list and representative test fixtures; OQ-P3-02 retention, caps and time window; OQ-P3-03 auto-add activation criteria and undo policy; OQ-P3-04 future plan versioning/correction rules; OQ-P3-05 reminder delivery mechanism and permission UX; OQ-P3-06 backup inclusion for rules and subscription metadata; OQ-P3-07 physical schema/migration and performance. No approval inferred from broad product approval.


### Implementation increment 01-B: pure review state
CaptureInboxReview.kt provides an executable pure state transition model only, not persisted consent or authorization. Gate generation and source eligibility are checked for ingestion; pending rows contain normalized synthetic candidates and opaque 64-hex token supplied by adapter; terminal reject/clear/expiry preserves token and expiry only. Proposed limits 500 pending and 2000 reserved pending+terminal slots; no live dedup eviction on overflow. Pending expires at 30 days, terminal token retained 90 days from decision. Actual keyed token generation, versioned consent storage, encrypted Room migration, atomic journal link, OS permission/lock race and user-facing inbox are unimplemented. No real source profile or auto-add approval inferred. Four JVM tests authored; new runtime evidence pending. Original logical contracts and OQ decisions retained.


### 01-C physical schema candidate (Room v7)
Three additive tables: capture_pending(token PK, observedAt, profile, kind, minor, currency, epochDay); capture_tombstones(token PK, expiresAt); capture_rules(id PK, version, enabled, priority, profile, kind, currency, minMinor, maxMinor, accountId, categoryId). References checked through repository/ledger on rule enable/evaluation and explicit confirmation; no direct financial FK to optional rule targets. Current rule version only; full immutable version history pending. Token HMAC derives domain-separated key from DB secret; only opaque synthetic event identifiers accepted. Repeated confirm uses stable capture:<token> ledger ID, audit and tombstone in one transaction. Data is kept inside existing SQLCipher database. Capture tables excluded from portable logical backup; pending/rules block restore to avoid remapping. Actual consent/permission/lock boundary and real source parsing still unimplemented; methods gated to synthetic debug package. No user-facing capture activation. Migration and connected tests pending actual execution.
