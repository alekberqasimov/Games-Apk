# FP-006 — Performance, accessibility and device acceptance plan v0.1
Proposed measurements, all NOT RUN for current package. Exact source/build, hardware/API/RAM/storage/thermal state/refresh rate, compilation mode, app state, dataset seed, iterations, test date and raw non-sensitive traces required. Release-like non-debuggable profileable benchmark variant, isolated synthetic ledger; actual production build separately verified. Do not collect user transactions. Old debug compilation evidence not performance proof.

| Metric | Proposed criterion | Method |
|---|---|---|
| Cold startup | existing <=2s; define usable state and P50/P95, lock/recovery separate | Macrobenchmark cold, at least 20 iterations per agreed device/config |
| Journal first page | p95 <=500ms | 100/10k/100k rows, fixed first-page query/UI ready |
| Search/filter | p95 <=700ms | indexed period/account/category, fixed predicates, full visible result |
| Entry commit | p95 <=500ms | commit+audit+visible state, exact reconciliation |
| Dashboard period | p95 <=1s | large dataset, separate currencies and period |
| Frame performance | proposed <=5% slow frames per agreed workload, report frame timing/refresh rate | macrobenchmark scroll/navigation, no persistent decorative animation |
| APK | preferred <=30MB | signed universal APK bytes, AAB and installed size separately |
| Crash free | target >=99.9% sessions only with sample/period denominator | measured aggregate evidence, not Play user-perceived crash metric |
| Memory/battery | baseline first, threshold approval pending | stress scrolling/repeated navigation, process memory, background work, thermal and battery |
| Offline | all core functions usable without network | airplane mode + failed ad/billing/consent |
| Accessibility | 48dp, semantic state, 200% text, contrast benchmark | TalkBack/manual + automated semantics and contrast checks |

## Scale gap
Existing documented 500 journal entries and 2000 audit cap are not 100k support. Review every full-list snapshot, transaction validation, aggregation, reconciliation and migration path. Proposed paged projections with indexed account/date/category/kind and currency-separated summaries; preserve exact integer arithmetic, full audit/link integrity and atomic writes. No silent truncation or weakening encryption. Query plans and memory tests required before approving schema/cap changes. Existing v5 data migration, backup/restore and P3 idempotency must be revalidated.

## Device coverage
API26 legacy, API28/29 auth compatibility, API30, API33 notifications, API35 and API36; select actual supported devices, representative low/mid/high memory and at least one 16KB runtime; emulator complements but does not replace physical acceptance. Phone narrow/normal/tablet, portrait/landscape, keyboard/insets, light/dark, AZ/RU/EN, all four layouts and three skins, system animation scale and reduced motion. Risk-based pairwise matrix plus every critical flow on reference device. Unavailable devices marked NOT RUN.

## Interaction contracts
Inputs state validation and error association; explicit Save/Cancel, stable focus and screen reader labels; no hidden destructive action; charts provide text values by currency/period; non-color selection/error state; no flashing; preserve safe draft or explain discard; lock masks content; ads never overlay controls. Future visuals/design tokens not fixed here. Accessibility contrast target as design benchmark, not claimed formal WCAG certification.
