# Play readiness register v0.1 — BLOCKED
2026-12-15. This is an evidence checklist, not a submitted declaration. No Play Console access/account type established. Current source baseline 3347e05b85cb9ee047aa3d4e298677120505ccd6 / 0.3.2-rc1-devtest. Only historic debug CI acceptance documented, no production package verified.

| Gate | Current state | Required evidence |
|---|---|---|
| API target | Configured API36 in runtime source | Exact signed AAB manifest and current Console check |
| 16KB support | Debug static alignment only | Actual 16KB runtime on native dependency, bundle validation |
| Account verification and track access | UNKNOWN | Owner redacted Console evidence |
| Production signing | NOT RUN | Upload cert, Play signing cert(s), protected signer, AAB verification |
| FP-SEC-002 | OPEN | Exact warning classification and resolution; no bypass |
| Privacy policy/controller/contact | DRAFT/OPEN | Accurate accessible page, in-app notice, owner/legal review |
| Data Safety | NOT SUBMITTED | Final data flow/SDK inventory, applicable track declarations |
| Financial Features | NOT SUBMITTED | Actual features reviewed; no false payment/banking claim |
| Ads/audience/content rating/app access | NOT SUBMITTED | Actual settings, questionnaire and review |
| Rights and licenses | OPEN | SBOM, assets/license review, naming/rights verification |
| Internal/closed testing | NOT RUN | Signed Play install, eligible testers and real feedback |
| Production access | UNKNOWN | Console decision (where required) |
| Pre-launch / independent review | NOT RUN | Exact build reports, fix/retest evidence |
| Localized listing | NOT APPROVED | Actual build screenshots/copy, AZ/RU/EN |
| Owner approval | NOT RUN | Signed scope, release evidence and accepted residual risks |

## Data inventory to reconcile
| Data | Intended location/use | Disclosure evidence |
|---|---|---|
| Ledger, accounts, labels, amounts, budgets/goals, audit | Encrypted device storage; no app-initiated transfer in core | Inspect exact manifest, traffic and files |
| Capture notification data | Proposed bounded local transient parse and encrypted minimized candidates | P3 not implemented; no raw retention; assess actual access and any transmission |
| PIN/device keys | Proposed device-local auth, existing DB key envelope | P4 evidence; no portable secrets |
| Backup/CSV/receipts | Explicit user-selected provider may be local or cloud; backup encrypted, CSV plaintext warning | Test actual paths and privacy disclosures, evaluate Data Safety definitions for user-directed transfers |
| Ads/SDK identifiers and diagnostics | Optional unapproved P5 scope | If enabled inventory actual SDK collection/purpose/sharing/consent; no claim of zero SDK data |
| Billing entitlement | Optional unapproved scope | If approved, verification/backend/privacy inventory; no billing tokens in ledger |
| Support correspondence | Owner-selected support channel, outside core | Minimized redacted inputs, retention/access policy pending |
Data Safety collection generally concerns transmission off device; local processing still requires truthful privacy disclosure. Do not simply mark no collection from offline-first claim. Reconcile active artifacts and applicable tracks. No app account in MVP; account-deletion rules evaluated if accounts introduced, separate from local data reset. Store policy changes rechecked at release.
