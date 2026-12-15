# Incident Management, RCA and CAPA v0.1
Proposed internal operating procedure; staffing and response commitments pending owner approval. No remote monitoring or response capability assumed.

| Severity | Example | Proposed handling |
|---|---|---|
| SEV1 | Credible financial data disclosure, corruption/loss, signing compromise or harmful-app verdict | Stop affected distribution/expansion, notify owner immediately on awareness, preserve evidence and assess scope |
| SEV2 | Major lock/restore failure, repeated duplicate posting, major accessibility or permission failure | Freeze affected feature/release, prioritize fix and targeted user guidance |
| SEV3 | Limited non-sensitive UI or performance defect | Track, reproduce, fix in planned update |
| SEV4 | Suggestion or low impact documentation issue | Backlog with owner and review |
Time targets proposed, not 24/7 service promise: SEV1 triage within 1h of staffed awareness, owner coordination same day; SEV2 within one business day; SEV3/4 scheduled. Jurisdiction-specific legal notification requirements separately assessed; do not assume these internal goals satisfy law.

Detect -> triage -> classify -> contain -> investigate -> recover -> retest -> close -> lessons. Capture version/package/source and redacted evidence only. Never ask users for PIN, key, full backup or bank credentials. Protect restricted evidence and chain of custody; no actual transactions in public issues. If install warning, identify source and exact wording, signer/hash; no disabling Play Protect, no sideload workaround. For compromised key use official Play/owner process and investigate affected artifacts. Halt rollout where supported; no remote wipe, no guarantee installed clients removed. Avoid downgrade; use compatible higher-version fix after migration tests. Offline app cannot guarantee remote shutdown. Owner/legal assess affected users and notification obligations and approve accurate communications.

Incident template: ID, detected/occurred UTC, reporter channel, version, severity/confidence, exposure, affected scope, evidence location, containment, root cause, corrective/preventive actions, owner, due date, test evidence, residual risk, closure approval. CAPA effectiveness measured against recurrence and regression results; close only with evidence. Proposed tabletop exercises: tampered APK/signing leak, interrupted restore, duplicate posting, revoked capture race, SDK leak, unavailable Play rollout. All NOT RUN.
