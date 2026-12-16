# v0.23 — Career, rank authority & duty gameplay (design checkpoint)

Status: PROPOSED, implementation NOT yet started. Basis: v0.22.0-B candidate. Keep all 15 existing rank indices and the rank_schema=2 saves unchanged. The player must always retain manual driving, patrolling and routine enforcement, even at senior ranks. All amounts and ranks are fictional game design, not legal advice or authentic law.

## What the code already has
- career_state.gd: 15 ranks with XP/reputation gates, automatic promotions, salary, 6 rotating objectives, 4 specialties, 6 one-time medals, per-shift pay settlement and persistence.
- dispatch_mission.gd: seven distinct incident kinds with scene-specific procedures and 5-second service completion, not a repeated multiple-choice questionnaire.
- fleet_state.gd: six patrol variants and four optional upgrades.
- patrol.gd: real fine evidence and procedural quality, citizen checks, custody, dispatch, pursuit, profile history, screen-size-aware tablet.
- Defects in design: rank is mostly economic and cosmetic; no promotion board or actionable responsibilities; small repeating objective pool; the time-based shift can feel like an arbitrary eight-minute grind.

## Priority A — Ranks and promotion
1. Introduce *promotion review* at the **end of a completed shift**, not after every XP event. Requirement: existing XP and reputation plus a minimum of completed, correctly documented service tasks and an exam exercise. No fines count/value quotas.
2. Preserve already earned ranks on save migration; avoid demoting or charging existing users. Legacy auto-promoted officers keep their rank, and promotion review starts only for their next rank.
3. Add a review card: current rank, progress, reputation, service quality, pending exam, unlocked authority. A failed review yields feedback and a retry in the next shift; no progression reset.
4. Permissions unlock at each rank but **do not disable basic gameplay**. Higher-level operations are optional and include bonus responsibility/reward with a separate skill check.
5. Shift-based salary frozen at shift start; a newly earned rank changes **next** shift's base salary only.

## Rank progression and useful duties
| Tier | Rank | Unlock / duty |
|---:|---|---|
| 0 | Стажёр | Guided checks, supervised routine patrol, evidence tutorials |
| 1 | Младший сержант | Independent stop and report |
| 2 | Сержант | One companion; basic patrol briefing |
| 3 | Старший сержант | Complex incident processing |
| 4 | Прапорщик | Road-safety checkpoint |
| 5 | Старший прапорщик | Coordinate a local patrol |
| 6 | Младший лейтенант | Lead one crew; operational assignment |
| 7 | Лейтенант | Dispatch two patrol units |
| 8 | Старший лейтенант | Multi-incident response |
| 9 | Капитан | Shift supervisor; quality review |
| 10 | Майор | District patrol coverage |
| 11 | Подполковник | Coordinate two districts |
| 12 | Полковник | Citywide service operation |
| 13 | Генерал-майор | Strategic duty scenarios |
| 14 | Начальник дорожной полиции | Optional command center and all field activities |

## Priority B — Service orders and task variety
- Duty selection in station before shift: general patrol, traffic enforcement, incident response, safety patrol (rank-gated as appropriate).
- Per-shift briefing contains **1 primary order + 2 optional dynamic orders**, with clear map areas, eligible evidence, task state and progress.
- Examples: verify a reported red-light violation only when recorded; respond to a breakdown; manage a two-vehicle crash only when two real candidates exist; escort a detained citizen to the station; cover a hazardous intersection; observe speed safely; respond to emergency without automatically rewarding force or fines.
- No forced targets for ticket count, fine amount or arrests. Reward only verified/proportionate work. Anti-farming case identifiers and repeats, no fabricated evidence.
- Short five-second interaction stages, but response travel remains playable. Mission manager must not spawn impossible NPC positions or conflicting encounters.
- Future B2: crew orders, nearby unit handoff, call prioritization and dispatch coverage when rank allows it.

## Priority C — XP, awards and wages
- XP based on **quality, complexity, safety**, not monetary penalty collected.
- Correct evidence, non-escalation where justified, lawful fictional detention and safe delivery add merit; accidental collisions, fabricated charges and expired calls reduce evaluation.
- Reward cap per shift and per-case idempotency; rank/reputation cannot be inflated by repeating the same parked NPC.
- End-of-shift report: base salary, duty bonus, dispatch bonus, quality, medals, deductions (if any), promotion eligibility, service statistics.
- Fines belong to department totals only, never personal wallet. Keep transaction and savings persistence across APK upgrades.
- Distinguish in-game service medals, career milestones and unlocked assignments; keep old medal IDs unchanged.

## Priority D — Presentation
- Career tab: a compact two-column duty/career dashboard at 16:9 phones, scrollable or paged on narrow phones; 15 ranks searchable/paged with clear locked/unlocked descriptions.
- Uniform/badge/epaulettes change visibly with rank, using original stylized non-official insignia; keep the four uniform presets.
- Dispatcher displays current order, evidence checklist, primary action, assignment owner and completion. No large full-screen blocker while driving.
- Maintain safe-area padding, existing steering arrows, wheel, joystick, gas/brake controls and 30-FPS conservative Android default. Avoid adding unbounded NPCs or heavy geometry.

## Delivery batches & acceptance
- **23-A**: safe persistence-aware rank review model and tests; no regression in XP, salary, promotions, legacy saves.
- **23-B**: duty orders and objective variety, quality scoring, durable anti-repeat state; all existing dispatch scenarios still valid.
- **23-C**: rank-aware career UI, optional command interactions, original rank insignia and phone layout.
- **23-D**: native Godot smoke + Android export, signing/package continuity, APK+ZIP, human test on real phone before stable release.

CI gates: old 22-B topology/navigation, traffic, custody, 8-minute shift settlement, 15 rank table integrity, old saves, exact one-time payouts, promotion review fail/retry, duties all reachable and non-farmable, controls at 1280x720/1664x720/1920x720, no FPS regression. Current 22-B build is a candidate and requires its own gate before 23 is based on it.

## Known questions and constraints
- Review thresholds and exam difficulty are balancing parameters, not fixed until code/test iteration.
- Higher officer ranks enable optional command duty without blocking everyday field work.
- Never claim production readiness without CI results and real phone acceptance.
