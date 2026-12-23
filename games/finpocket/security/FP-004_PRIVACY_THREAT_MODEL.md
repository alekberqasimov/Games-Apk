# FP-004 privacy and threat model v0.1
Design review only, residual risks not accepted. Data flow: OS notification -> consent/source gate -> bounded transient parser -> encrypted normalized pending candidate -> explicit user review -> atomic journal transaction. No external network, bank credentials, SMS, accessibility capture, raw archive or ad data transfer.

| Risk | Initial severity | Control | Verification / residual |
|---|---|---|---|
| Unrelated sensitive notifications visible to granted listener | High | Explain OS-wide potential access; filter package before payload processing, ignore OTP/private content, no raw persistence | A02,A04,A06,A08; platform grant remains broad |
| Forged/misleading payment notice | High | Source profile is not proof; review only; no auto posting from arbitrary text | A06,A09,A15,A22 |
| Duplicate expenses from callbacks or manual records | High | Stable delivery key, atomic candidate decision, semantic match review | A12,A14-A17 |
| Revocation race | High | Generation invalidation before queue cleanup; recheck in serialized commit | A30,A31 |
| Disclosure via logs/telemetry/backup | High | No raw payload/amount/merchant in logs; encrypted normalized store; capture excluded from default backup | A08,A32,A35 |
| Wrong subscription amount or renewal | Medium | Effective dated versions; explicit owner review and existing schedule link | A24-A29 |
| Notification source changes, OEM restrictions or process death | Medium | Supported-source versioning, connection status and manual fallback; no completeness claim | A03,A05,A14 |
| Input flooding and storage exhaustion | High | Bounds, queue cap, drop new suggestions safely; no unbounded retry | A33 |
| Local device compromise or unlocked device | High | Existing encrypted storage; Package 4 app lock/recovery gate; explain residual risk | A32, SEC-03/19/20 |
| Rule abuse/false positives | High | Suggest-only default; auto-add gated, rule audit and conflict handling | A19-A23 |
| Accidental notification content on lock screen | Medium | Generic reminders by default, no amount/merchant text without explicit setting; opt-in | A26 |
| Data reset/restore reactivates access | High | Restore does not restore grant or enable capture; clear queues, keys and tokens on reset | A30,A31 plus Package 4 acceptance |

## Disclosure draft (meaning, not finalized UI copy)
When you choose to enable transaction detection, Android may grant FinPocket access to notifications from other apps. FinPocket will process only supported sources you select, on this device, to suggest financial entries. It does not read SMS, collect passwords or send notification content to a server. Raw notification text is not saved. You can decline, disable or revoke access and clear unconfirmed suggestions; confirmed financial records remain until you choose to remove them separately. Manual entry works without access. Final translations, actual behavior and Data Safety declarations require review before release. Do not state a claim not established in the implemented build.

## Security gates
SEC-04/06/07/08/10/16/20 and ST01/ST04/ST05/ST08 must be reviewed with exact evidence. Source package allowlist and grammar are pending. Risk owner: product owner for residual decision, developer for remediation; no high risk accepted by this design. Review current Android API restrictions and Play User Data policy again before release. References in FP-004_SRS.md.
