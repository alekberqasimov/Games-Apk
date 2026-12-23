# Play readiness register v0.2 — BLOCKED
2026-12-15. QA-K parallel release review; inspected source 9aeab135cac21bce58156be8b26b15eb699e88ea, 0.3.16-rc1/code24. No Console access or declaration submission. Exact QA-J release run 49526905973 and quick run 49526905984 in progress at inspection. Prior QA-H release 49513602346 failed Android tests (32/35 passed); static compile/lint/unsigned artifact inspection passed. Do not transfer prior evidence to exact QA-J.

| Gate | Current state | Required evidence |
|---|---|---|
| API target | Source compile/target36, min26 | Exact signed AAB manifest and current Console check |
| 16KB support | Earlier static ELF/ZIP alignment passed; actual 16KB runtime unverified | Exact candidate static and runtime evidence |
| Account verification and track access | UNKNOWN | Owner redacted Console evidence |
| Production signing | NOT RUN | Upload cert, Play signing cert(s), protected signer, AAB verification |
| Private UAT | BLOCKED: Games-Apk is public; workflow requires private repository | Owner-approved separate restricted distribution route, exact release branch CI and persistent UAT key |
| FP-SEC-002 | OPEN | Exact warning classification and resolution; no bypass |
| Privacy policy/controller/contact | DRAFT/OPEN | Accurate accessible page, in-app notice, owner/legal review |
| Data Safety / Financial Features | NOT SUBMITTED | Exact data flows, SDK inventory and applicable Console declarations |
| Ads/audience/content rating/app access | NOT SUBMITTED | Actual scope, questionnaire and review |
| Rights and licenses | OPEN | SBOM, assets/license review, naming/rights verification |
| Internal/closed testing | NOT RUN | Signed Play install, eligible testers and real feedback |
| Production access | UNKNOWN | Console decision where required |
| Pre-launch / independent review | NOT RUN | Exact build reports, fix/retest evidence |
| Localized listing | NOT APPROVED | Actual build screenshots/copy, AZ/RU/EN |
| Owner approval | NOT RUN | Approved scope, release evidence and accepted residual risks |

## Candidate data inventory (source inspection, not runtime attestation)
| Data | Current source | Required evidence |
|---|---|---|
| Ledger, wallets, fields, plans/goals, audit | Persistent encrypted Room/SQLCipher in release/UAT | Exact merged manifest, network and file tests |
| Payment notifications | No listener declared; structured manual text review only | Verify absent special access and transmission |
| Device authentication | Optional system credential/biometric UI gate; no app PIN; not key-bound | Lifecycle, key invalidation and recovery review |
| Backup and CSV | Explicit system picker, encrypted portable backup; plaintext CSV with confirmation; restore into pristine destination only | Provider behavior, recovery and privacy tests |
| Local reminders | Optional generic daily reminder, local time, no DB access in receiver | API33+ permission denial/revoke, reboot and time-zone tests |
| Advertising/billing | No AdMob/UMP/billing dependency in inspected app Gradle file | Exact dependency/merged manifest/network verification; future scope not approved |
| Support | Owner-selected support channel outside core | Contact, retention/access policy pending |

No INTERNET, SMS, contacts, location, broad storage or notification listener in the inspected main manifest. Main manifest is not the merged APK manifest. Data Safety collection generally concerns transmission off device; user-directed provider transfers and all active SDKs/tracks require assessment. No account creation in candidate; local data reset is separate from account deletion. No claim of zero collection or policy approval before exact evidence and owner review. Recheck official Play requirements before submission.
