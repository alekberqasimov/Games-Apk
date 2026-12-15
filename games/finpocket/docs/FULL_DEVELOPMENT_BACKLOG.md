# Full development backlog — 2026-12-15
Owner direction: complete outstanding documented functionality incrementally in large coherent batches. Do not substitute release-only QA for functional completion. Baseline 0.3.16 exact QA-L-B dual profile release CI successful; 0.3.17 candidate untested at drafting. This is a parent-level gap register, not an exhaustive 212-detail code audit. RTM_CONSOLIDATED remains authoritative for IDs and planned tests. Retain all open decisions until resolved; no implied consent to real bank data access, pricing, provider setup or privacy-sensitive activation.

| Package | FR scope | Remaining work / acceptance |
|---|---|---|
| DEV-01 | 008/012/023/024 | Pure capture/rule contracts (started), encrypted inbox/rules/tombstones, atomic review/link, source-specific approved grammar/fixtures, consent and listener, revocation/lock/retention/overflow, safe activation/undo; no unsupported bank profiles or auto-add |
| DEV-02 | 002/003/005/006/011/022/024 | Complete budget thresholds and carry, goal disposition/correction, schedule future-version/correction, subscriptions trial/price change/renewal, generic opt-in reminders and actual permission/reboot tests |
| DEV-03 | 015/016 | App-specific PIN policy and implementation if approved, auth/Keystore/recovery review, encrypted backup/restore options and reset/fault/upgrade tests; no unsafe overwrite or silent loss |
| DEV-04 | 004/009/010/013/014/022 | Extended field types started, category colors/order, required/default/order fields, receipt import and bounded encrypted storage, CSV mapping/export completeness, opening balance/refund/correction and FX decisions |
| DEV-05 | 001/004/005/007/013; NFR | 100k rows and audit capacity: indexed persistence, paging, bounded snapshots, migration/backup/import architecture, exact reconciliation and real device benchmarks; no arbitrary cap removal |
| DEV-06 | 017/018 | Optional local achievements/streaks, disable/clear/retention, consent-gated test ads and optional cosmetic rewards; provider/audience decisions before activation. Premium remains proposed separate approval |
| DEV-07 | 001/007/019; NFR | Final UI/UX after functional closure; icons, responsive layout, charts, contrast, TalkBack, 200% font, AZ/RU/EN, offline/errors and navigation parity |
| DEV-08 | all 24 FR / 19 NFR / 20 SEC | Reconcile each 212 detail IDs to code and test evidence, 211 planned tests mapped to executable/manual acceptance; explicit unresolved/conditional/deferred classification, no false PASS |
| DEV-09 | P6 | Signing, private UAT route, independent security/privacy, physical device and upgrade tests, release scope approval, Play Console disclosures and publication |
| Post-MVP | 020/021 | Debt and calculators documented as later scope; separate implementation/design required, not silently deleted. XLSX/PDF, widgets, cloud/family and unapproved Premium remain separate proposed/later features. |

## Work order
Preserve stable branch, additive changes on separate branches, compile and test exact commits; batch related work while avoiding untested coupled data changes. Maintain backlog with evidence by ID. Every implemented feature must have acceptance coverage; source-only work is not a finished APK. Do not treat passing regression suite as proof all planned features exist. No production release before mandatory safety/owner gates.

## Current increment
DEV-01-A / DEV-04-A: pure synthetic rule foundation and 3 additional typed fields; not full capture or field package. Next DEV-01-B / DEV-04-B: new code CI, encrypted persistence/backup tests, then encrypted review/rule data contracts. All uncompleted tasks remain open.
