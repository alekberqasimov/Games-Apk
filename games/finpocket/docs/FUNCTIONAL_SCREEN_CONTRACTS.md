# Functional screen inventory v0.1 — pre-visual design
26 logical screens/screen groups, not a final navigation design or mockup. Existing five primary tabs maintained pending owner approval. Every screen defines loading/empty/error/locked/offline and large-text/TalkBack states as applicable; mutations only through existing or specified command boundary. No ads in data-entry or sensitive flows; no financial values in ad adapter. Stable semantics IDs and localized AZ/RU/EN. Capture/rules/ads/Premium not shown as working until implemented and eligible.
| ID | Screen | Functional content/actions | Route | Parent |
|---|---|---|---|---|
| SC01 | Onboarding | Locale, starter wallet choice, optional lock; no permission coercion | Home | FR-007/013/016/019 |
| SC02 | Home | Currency balance, actual/plan, quick actions, wallets/budget/calendar | Journal/Wallets/Goals/Analytics | FR-001/002/003/005/013 |
| SC03 | Journal list | Date/account/category/kind filters, search, paging, empty/error | Entry detail/editor | FR-004/022 |
| SC04 | Entry editor | Amount, kind, wallet, category, date, typed fields; explicit save/cancel | Journal detail | FR-004/010/013 |
| SC05 | Entry detail | Provenance, linked records, audited correction/refund where approved | Journal/audit | FR-004/022 |
| SC06 | Wallets | Currency, balance, create/rename/archive, eligible transfers | Wallet detail/editor | FR-013 |
| SC07 | Category manager | Hierarchy, icon, archive/delete impact; color/order deferred until approved | Category editor | FR-009 |
| SC08 | Field designer | Type, required/default/options, historic values, archive | Category editor | FR-010 |
| SC09 | Budget | Period/currency/category limit, actual/remaining, copy/rollover policy | Budget editor | FR-002 |
| SC10 | Goals | Target/date/status, progress, linked reserve, contribution/withdrawal | Goal detail | FR-003 |
| SC11 | Analytics | Actual/plan and currency-separated charts with text equivalent | Period/report detail | FR-005 |
| SC12 | Calendar | Due/overdue occurrences, plan editor, explicit resolution | Schedule/detail | FR-006/023 |
| SC13 | Subscriptions | Local plan/renewal/trial, pause/end; no external cancellation | Calendar | FR-011 |
| SC14 | Capture setup | Disclosure, consent, actual grant, selected sources, pause/revoke | Android settings/inbox | FR-008/024 |
| SC15 | Review inbox | Minimized candidate list, edit/link/confirm/reject, possible duplicate | Journal/candidate | FR-008/022/023 |
| SC16 | Rules | Scope, priority/conflict, dry run, disable; auto-add off | Rule editor | FR-012 |
| SC17 | Settings | Language/theme/layout/skin/motion, privacy, data, notification controls | Settings subflows | FR-007/019/024 |
| SC18 | Lock/security | PIN and supported biometric setup, locked/recovery states | Authorized route only | FR-016 |
| SC19 | Backup/restore | Scope/passphrase/picker, validation preview/replace, recovery | Privacy | FR-015 |
| SC20 | Import/export | Scope/plaintext warning, CSV mapping/errors/duplicate review | Journal | FR-014 |
| SC21 | Receipt | Explicit picker, encrypted attachment and deletion | Entry detail | FR-010/014 |
| SC22 | Privacy/reset | Data categories, separate consent, external-copy warning, destructive confirmation | Onboarding on reset | FR-016/024 |
| SC23 | Audit history | Local versioned actions, links, correction paths | Entry detail | FR-022 |
| SC24 | Achievements | Optional local cosmetic milestones, disable/clear | Settings/Home | FR-017 |
| SC25 | Ad privacy | Consent choices and approved placement only; no ad on safety flows | Settings | FR-018 |
| SC26 | Premium (conditional) | Approved products/terms and restore only if separately accepted | Settings | PROPOSED-NEW |
## Shared interaction invariants
Amount input positive minor units, currency explicit, date localized but storage stable. Transfer destination distinct same currency in current scope. Save pending blocks duplicate taps, success after committed result, failure does not fabricate success. Back/cancel preserves committed data and safe draft policy. Lock masks data and invalidates stale operations. Destructive action includes affected records and explicit confirmation, never silent deletion. Charts provide equivalent text. Visual design FP-UX5-C may choose components, typography, artwork and animations only after core routes and requirements reviewed. No new runtime source.