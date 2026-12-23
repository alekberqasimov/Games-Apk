# FinPocket documentation index v0.2
As of 2026-12-15; review-ready draft, not final approval. Start [BRD](BRD.md), [PRD](PRD.md), [FRD](FRD.md), [SRS](SRS.md), [NFR](NFR.md), [TRD](TRD.md), [RTM](RTM_CONSOLIDATED.md), [functional screens](FUNCTIONAL_SCREEN_CONTRACTS.md), [open decisions](OPEN_DECISIONS.md), [implementation baseline](IMPLEMENTATION_BASELINE.md). Package specs and tests linked in SRS. Existing source history retained. 24 FR, 19 NFR, 20 SEC, 212 detailed requirements, 211 planned test IDs and 26 screen groups. 38 open decisions. Documentation approval, implementation, CI, device acceptance and release are distinct gates.
## Release-first recommendation (not owner-approved)
1. Review core semantics, current gaps, scope and safety decisions; approve narrow offline release or full scope. 2. Close P1/P2 core accounting, paging, correction and reminder gaps selected for release. 3. Implement P4 security, backup/recovery, reset and export; optional P3 capture only when approved and privacy gates pass. 4. Complete visual FP-UX5-C and functional accessibility with same contracts. 5. Full regression, independent audit, owner-signed UAT and production AAB; Play account/declarations/testing and approval. Ads/Premium later unless explicitly approved and tested. No shortcut through Play gates.

- [Release gate and private UAT plan](RELEASE_GATE.md) — QA-G draft; no release approval.


## Completion execution controls (D22)
- [Full implementation execution register](FULL_IMPLEMENTATION_EXECUTION_REGISTER.md): all 212 original detail requirements and 211 unique acceptance IDs, grouped by development package; per-row code/evidence review required.
- [Completion runbook](COMPLETION_RUNBOOK.md): work sequence, blockers, acceptance criteria, dependency/owner gates, direct GitHub-only policy.
