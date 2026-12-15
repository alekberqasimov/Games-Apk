# Package 6 release and operations acceptance v0.1
All new planned cases NOT RUN; current debug does not satisfy any production gate. Record SHA, channel, device/API, tool/version, evidence, actual outcome and reviewer. N/A only with documented applicability decision.
| Test | Requirement | Expected |
|---|---|---|
| R001 | FP9-001 | Reconcile release manifest against source and approved change request. |
| R002 | FP9-002 | Inspect application IDs, signatures, build types and channel evidence. |
| R003 | FP9-003 | Review repository protections, environment approval, workflow permissions and audit. |
| R004 | FP9-004 | Compare exact source/run/manifest, local checksum and approved distribution reference. |
| R005 | FP9-005 | Validate bundle, upload certificate, Play-signed install and package identity. |
| R006 | FP9-006 | Inspect exact output and download references, verify file hashes. |
| R007 | FP9-007 | Simulated release with missing test, stale source or unresolved critical finding is blocked. |
| R008 | FP9-008 | Test supported old-to-new upgrade and interrupted migration with synthetic data. |
| R009 | FP9-009 | Review Play Console track and release plan; no first-release staged-rollout claim. |
| R010 | FP9-010 | Exercise rollout halt and compatible higher-version hotfix plan. |
| R011 | FP9-011 | Review mapping, exact standards snapshot and missing/N/A cases. |
| R012 | FP9-012 | Authorized isolated device inspection and backup extraction tests. |
| R013 | FP9-013 | Execute P4 cases and independently review cryptographic design. |
| R014 | FP9-014 | Manifest diff and unauthorized intent/URI tests. |
| R015 | FP9-015 | Authorized test traffic inspection; no ledger/notification payload leakage. |
| R016 | FP9-016 | Fuzz/boundary test evidence and atomic ledger reconciliation. |
| R017 | FP9-017 | Review pinned dependency graph and scan versions/results; no open critical/high exploitable issue. |
| R018 | FP9-018 | Workflow/secret boundary review; untrusted build cannot sign. |
| R019 | FP9-019 | Actual minified install and storage/upgrade tests; static alignment alone insufficient. |
| R020 | FP9-020 | Signed review scope, evidence and remediation/retest report. |
| R021 | FP9-021 | All blockers have accountable remediation; lower-risk exceptions expire. |
| R022 | FP9-022 | Change impact mapping and retest gate. |
| R023 | FP9-023 | Inspect exact AAB target SDK and current Console eligibility. |
| R024 | FP9-024 | Play bundle checks, ELF/ZIP alignment and 16KB runtime evidence. |
| R025 | FP9-025 | Authorized Console evidence, personal data redacted. |
| R026 | FP9-026 | Evidence of applicable requirement, tester continuity and production-access decision. |
| R027 | FP9-027 | Owner verifies Play settings and certificate fingerprints; no secrets in repo/chat. |
| R028 | FP9-028 | Legal/owner review and publicly accessible policy; no unsupported claims. |
| R029 | FP9-029 | Compare data inventory and observed traffic to declaration and active artifacts. |
| R030 | FP9-030 | Owner reviews actual features/form and applicable local legal requirements; no false lending/banking claim. |
| R031 | FP9-031 | P3 evidence, permission review and reviewer walkthrough. |
| R032 | FP9-032 | Owner-reviewed Console checklist with actual feature states. |
| R033 | FP9-033 | Compare store copy and screenshots with signed exact build. |
| R034 | FP9-034 | Verify absence or approved configuration and P5 evidence. |
| R035 | FP9-035 | Document outstanding jurisdiction and rights questions; no legal approval assumed. |
| R036 | FP9-036 | Actual Console and tester evidence, no invented feedback. |
| R037 | FP9-037 | Classify warning and document resolution independently of valid signature. |
| R038 | FP9-038 | Run tabletop and inspect redacted incident record. |
| R039 | FP9-039 | Test support intake and redaction process. |
| R040 | FP9-040 | Tabletop severity and stop-distribution decision. |
| R041 | FP9-041 | Tabletop evidence collection, access and retention review. |
| R042 | FP9-042 | Simulate unavailable network and already installed affected version. |
| R043 | FP9-043 | RCA/CAPA record and regression evidence. |
| R044 | FP9-044 | Incident exercise with unknown jurisdiction and exposure; no universal statutory deadline assumed. |
| R045 | FP9-045 | Fault-injection/recovery and compatible update evidence. |
| R046 | FP9-046 | Review monitoring plan; inadequate sample marked unmeasured. |
| R047 | FP9-047 | Review dated maintenance checklist and owners. |
Exit requires all applicable cases, mandatory gates, independent review, actual owner/Console decisions and production approval. No fake testers or submission.
