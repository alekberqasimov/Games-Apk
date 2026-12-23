# FP-006 monetization and quality risk register
Proposed controls; no residual risk acceptance. SEC-04/05/06/09/11/12/13/16/18/20; ST03/ST04/ST06/ST08. All tests pending.
| Risk | Initial severity | Control |
|---|---|---|
| Coercive engagement or spending incentive | Medium | Local optional milestones, no rewards for spend, no financial mutation |
| Financial data crosses ad adapter | High | Typed isolated interface, no snapshots/merchant/amounts, traffic and SDK review |
| Consent stale or revoked | High | Refresh/eligibility gates, generation invalidation, no stale callbacks |
| SDK collects undeclared data | High | Inventory, manifest/SBOM, traffic review and accurate declarations |
| Accidental ad clicks or obstructed controls | High | Excluded surfaces, reserved space and accessibility tests |
| Invalid ad traffic | High | Official test mode, no live clicks/reward for clicks, bounded lifecycle |
| Duplicate or monetary reward | High | Nontransferable cosmetics, deterministic idempotent grant |
| False entitlement or pending purchase | High | Verified grant/acknowledgment, no pending access, separate architecture |
| Expired entitlement locks user records | High | Core safety/access never paywalled |
| Performance regression from SDK/animation | Medium | Offline core, deferred load, benchmark, suspend ads |
| 100k refactor corrupts totals | High | Migration and exact ledger/audit reconciliation, no cap-only change |
| Accessibility regression | High | 48dp, semantics, non-color cues, large text and device matrix |
| Misleading privacy or subscription claims | High | Owner/legal review and actual disclosure, tracker distinct from purchase |
Block production on data leakage, consent failure, high exploitable issues, unsafe purchases or loss of access to existing records. Optional ads/purchases remain off until approved. Independent security/privacy review and actual Play requirements verified again before launch.
