# FP-002/003 — Core and calendar detailed SRS v0.1
2026-12-15 | Consolidation draft. Existing implemented subset is not reclassified as accepted. Preserve FR IDs, v5 records and source 3347e05b85cb9ee047aa3d4e298677120505ccd6. Pending extensions and policy choices require approval. All C-series tests NOT RUN on exact candidate.
| Detail | Parent | Module | Requirement | Test |
|---|---|---|---|---|
| FPC-001 | FR-001 | Dashboard | Show selected-currency balance, actual income, expenses, net and recent entries; separate planned from actual. | C001 |
| FPC-002 | FR-001/007 | Dashboard | Four workflow layouts retain all core routes and independent appearance settings. | C002 |
| FPC-003 | FR-013 | Wallets | Create, rename, archive/delete only where safe, select explicit supported currency and show balance. | C003 |
| FPC-004 | FR-013/004 | Wallets | Represent opening balance through an explicitly classified audited operation; define inclusion in reports before implementation. | C004 |
| FPC-005 | FR-004/013 | Journal | Record income and expense with positive minor-unit amount, wallet, category, date and applicable required custom fields. | C005 |
| FPC-006 | FR-004/013 | Journal | Same-currency internal transfers debit/credit two distinct eligible accounts atomically; no expense or income. | C006 |
| FPC-007 | FR-004/013 | Journal | Cross-currency transfer remains proposed separate scope until explicit actual debit/credit amounts, fee and rounding policy approved. | C007 |
| FPC-008 | FR-004/022 | Journal | Edit/delete and correction must respect schedule/goal/import links, preserve audit and reject invalid transitions. | C008 |
| FPC-009 | FR-004/022 | Journal | Refund/reversal references original when available; partial and repeated refund caps and accounting classification require decision. | C009 |
| FPC-010 | FR-004 | Journal | Search/filter by date, currency, wallet, kind, category and permitted note/field; deterministic sorting and paging. | C010 |
| FPC-011 | FR-009 | Categories | Create/edit/archive income/expense categories and parent links; validate same kind, cycles and usage. | C011 |
| FPC-012 | FR-009/004 | Categories | Reassign and delete only with explicit impact preview, valid target and atomic update of dependent records/links. | C012 |
| FPC-013 | FR-009/007 | Categories | Choose icon at creation or edit; stable appearance keys and persistence, optional color/order future scope. | C013 |
| FPC-014 | FR-010 | Fields | Category-specific custom field definitions, required flag and supported types; validate values at commit. | C014 |
| FPC-015 | FR-010 | Fields | Additional multi-select, amount/date-time, rating, URL/notes and attachment types require separate typed contract and migration. | C015 |
| FPC-016 | FR-002 | Budgets | Define monthly/yearly limits by currency and optional category; exclude transfers and separate actual from forecast. | C016 |
| FPC-017 | FR-002/006 | Budgets | Copy/rollover semantics and category hierarchy aggregation require explicit policy; proposed alerts 75/90/100% only once per approved threshold event. | C017 |
| FPC-018 | FR-003 | Goals | Create goals with target amount/currency/date/priority/status; show remaining and required contribution. | C018 |
| FPC-019 | FR-003/013 | Goals | Use existing linked reserve/account and audited movements for contributions/withdrawals; no double expense. | C019 |
| FPC-020 | FR-003/022 | Goals | Pause, complete, cancel and correct goals with explicit disposition of linked reserve; no automatic loss. | C020 |
| FPC-021 | FR-005 | Analytics | Daily/weekly/monthly/yearly and custom period actuals by currency, category and account; half-open intervals. | C021 |
| FPC-022 | FR-005/006 | Analytics | Forecast limited to known unresolved planned amounts plus current records; disclose no predictive balance guarantee. | C022 |
| FPC-023 | FR-006 | Calendar | Schedule recurrence with due date, explicit local zone, amount, eligible category/account; show upcoming/overdue occurrences. | C023 |
| FPC-024 | FR-006/023 | Calendar | Review/confirm or explicitly link/skip occurrence via existing ledger transaction and stable identity. | C024 |
| FPC-025 | FR-006/022 | Calendar | Future schedule revision and correction preserve historical occurrence decisions; pause/new plan until versioning approved. | C025 |
| FPC-026 | FR-006/024 | Reminders | In-app reminders and separately optional OS reminders; generic text default, permission denial safe; no payment execution. | C026 |
| FPC-027 | FR-007/019 | Settings | Locale AZ/RU/EN, theme, workflow layout, skin and motion independent of monetary data; persisted on restart. | C027 |
| FPC-028 | FR-007/013 | Onboarding | Current zero-balance cash/card AZN and USD wallet defaults documented; no synthetic transactions; owner must decide empty vs starter wallets. | C028 |
| FPC-029 | FR-004/022 | Audit | Preserve immutable change history, identity and source links; expose understandable timeline without raw notification or secrets. | C029 |
| FPC-030 | FR-004/005/013 | Core scale | Replace whole-ledger snapshots and fixed caps only through approved paging/index/migration plan; never silently truncate history. | C030 |
| FPC-031 | FR-016/007 | Core recovery | On storage/key/migration failure show recoverable error; do not recreate database or expose stale sensitive state. | C031 |
| FPC-032 | FR-019 | Core usability | Every critical action has explicit validation, empty/loading/error/locked/offline states and accessible Save/Cancel; no visual artwork commitment. | C032 |
## Core gates
P1: journal/field/category/wallet integrity, budget and goal corrections, full migration and exact runtime test. P2: recurrence, immutable resolutions, timezone and optional reminder permission. Scale and P4 recovery cross-cut both. Current 500-entry/2000-audit caps are technical limitations, not product tier. Current starter wallets documented; old statement "zero initial accounts" corrected to zero initial balances and no transaction fixtures. Cross-currency transfers, opening balance treatment, refunds, reassign/rollover, full custom fields, schedule revisions and data limits remain unresolved. No scope expansion assumed.