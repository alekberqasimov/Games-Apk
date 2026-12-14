# Functional requirements v0.1
All are approved scope or proposed implementation details; not implemented unless STATUS says so.
| ID | Requirement | Acceptance |
|---|---|---|
| FR-001 | Dashboard: balance, inflow/outflow, goals, recent entries | Reconciles to journal by currency and selected period |
| FR-002 | Monthly/yearly budgets, category limits, rollover/copy, 75/90/100 alerts | Exact totals; overspend visible; transfers excluded |
| FR-003 | Goals: amount, currency, date, period, priority, state, contributions/savings withdrawal | Progress, remaining amount and required periodic saving correct; no duplicate expense |
| FR-004 | Journal: income, expense, transfer, savings, refund; edit/delete/search/filter | Atomic writes; reversals and audit history |
| FR-005 | Daily/weekly/monthly/yearly analytics and forecasts | Per-currency totals; no misleading FX or forecasts |
| FR-006 | Calendar, scheduled payments and reminders | Time zone handling, no double posting, permission refusal safe |
| FR-007 | Settings, theme, currency, language, privacy | Persists across restart |
| FR-008 | Optional local Google Play/bank notification expense detection | Consent first; allowlist, review, reject/edit, manual fallback |
| FR-009 | Custom categories/subcategories, labels/icons/colors/order/budget limits | Add/edit/archive/reassign/delete unused without data loss |
| FR-010 | Custom fields: text, number, amount, date/time, single/multi-select, checkbox, rating, receipt attachment, URL, notes | Category scope, required/default/order validation; historical values retained |
| FR-011 | Subscription manager, renewal, trial end, price change reminders | No auto-cancellation or claim of complete external subscription list |
| FR-012 | User rules by source/type/merchant/currency/amount, category/account/action | Explicit opt-in auto-add, priority conflict resolution, disable/undo |
| FR-013 | Accounts/wallets, cash/card, opening balance, transfers | Balance per account/currency; no bank credentials |
| FR-014 | CSV export/import, manual receipt import; XLSX/PDF later | Preview mappings, duplicate validation, explicit file picker; safe CSV quoting |
| FR-015 | Local backup/restore | Versioned encrypted export, validation and atomic restore |
| FR-016 | PIN/biometric, privacy, data reset | Consent revocation effective; no secret logs; delete database and attachments |
| FR-017 | Optional achievements/streaks | No cash rewards, no ads required for essential features |
| FR-018 | AdMob/UMP: banner and optional rewarded cosmetic extras | No ad before consent eligibility; debug test IDs; ads failure doesn't block |
| FR-019 | Complete AZ/EN/RU, system/default and user override | Locale switch without data loss; proper plurals/formatting |
| FR-020 | Debt management | Later; no lending or credit scoring |
| FR-021 | Financial calculators | Later; disclose assumptions |
| FR-022 | Audit trail for edits and automated entries | Local history, source and undo |
| FR-023 | Duplicate detection across notification and manual entry | Exact idempotency, ambiguous match review; refunds separately |
| FR-024 | Notification settings/permissions | Opt-in; granular sources; revoke and clear pending data |
