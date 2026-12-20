## 1.7.0-rc.6 · Проверка на настоящем телефоне

Обновить Android Test без удаления старой игры; проверить свой профиль, выбор справа сверху, касания вокруг выреза, ходьбу/прицел, магазин и возврат снаряжения после смены. Физический телефон, нагрев и выпуск Google Play не подтверждены. Алкотестер остаётся намеренно случайной заглушкой.

---

# Traffic Police 1.7.0-rc.5 · Приёмка

Локально закрыты воспроизведение дублирующих действий и типовое ночное скопление обычных машин на трёх входных сценариях. Физический Android и точное сохранение №316 остаются открытыми.

---

# 1.7.0-rc.4 · Следующая проверка на устройстве

Закрыт нативный регрессионный сценарий «два независимых вызова». Открыто: физический Android, ночь, читаемость разметки и состав патрулей на снимке вызова №316.

Дневная и ночная читаемость круга с двух камер, касание рации при поступлении нового вызова, возврат после отмены пробки; не менять оружие или кабину в рамках этих исправлений.

---

## 1.7.0-rc.3: used-car purchase vertical slice

On an actual phone update the Test app over RC2 without deleting saves. Walk to the market parking off duty, inspect the civilian's offer and then choose whether to buy. Verify that the car shown at the market becomes the real selected personal car, and the receipt and remaining wallet balance are present on the next launch. A broader stall catalogue, additional vehicles and graphical quality are separate passes.

## 1.7.0-rc.2: equipment selection stage 01

Validate test update over RC1, touch accuracy, legibility and safe areas on a real Android device. This is only the approved equipment selection interface, not a new underlying tool or input mode.

## 1.7.0-rc.1: ordinary dispatch and career loop

On-device Test checks: update over RC12 without deleting saves, play Lost Cargo from the existing dispatcher, check both walking interactions and the career receipt after restart, then check a settled shift. RC12 cockpit/walking visual controls are unchanged. This candidate is not a Play release.

## 1.6.0-rc.12: compact field HUD

Next phone check: update the Test app over the previous Test build, then walk during a shift, approach a door, patrol car and citizen, accept a call by radio and check the returned RC10 cockpit. Use a fresh profile only if safe; do not erase existing saves to test first-run hints. Android runtime and production release are separate gates.

## 1.6.0-rc.11: first shift, dispatcher, cockpit

Validate in-place update from RC10 on a real Android Test installation; check the five primary cockpit switches, daylight/night legibility, steering+pedal reach with actual thumbs, small notched windows, and sustained on-device performance. Preserve RC10 as fallback; do not uninstall the Test profile merely to exercise first-run guidance.

## 1.6.0-rc.10 candidate: contextual HUD

- [Walking HUD regression and phone checks](docs/RC10_CONTEXT_HUD_QA.md). Keep driving and role radio/duty checks.
- Next: Android Test install over RC9, legibility and safe areas on a real phone; 20–30 minute drive, heat and 16 KiB device acceptance. No store action.

## 1.6.0-rc.9 candidate: played-path reliability

- Own-base shift closure; no remote retirement; keep independent field vehicle exit.
- Radio request/offer/accept+handoff and stationary traffic ownership regression checks.
- [Observed behavior and remaining phone tests](docs/RC9_PLAYTEST_QA.md). No store action.

## 1.6.0-rc.8 candidate: roadside and city follow-up

- [Candidate acceptance](docs/RC8_ROADSIDE_AND_GARDEN_QA.md): mobile fuel, original settings fallback, a second independently walkable social park. Towing for out-of-fuel is not included.
- Pending: install over previous Test on a phone, sustained city play/thermal check, 16 KiB Android runtime, and separately authorized Play steps.

## 1.6.0-rc.7 candidate: immediate duty flow

Retest stopped exit/end/resignation independently, literal zero fuel and reserve rearming, five social venues, all three actual radio handoffs and interrupted cases on a physical phone. Keep physical 16 KiB launch, 20–30 minute heat and frame pacing, and future production AAB/Play readiness as explicit separate acceptance gates.

## 1.6.0-rc.6 candidate: ownership, specialization, graphics and Android packaging

- Verify garage entry, owning/switching/delivering/reselling, independent fuel/parts, and exact migration without cash duplication.
- Preserve manual graphics during launch/resume/slow frames. Compare old and new CPU hot paths on the same fixture; do not claim whole-game FPS or phone temperatures from subsystem timing.
- Verify three real police profile routes and ordinary work/pay without restrictions or retroactive bonuses.
- Separate recent Android compatibility (signed APK Static ELF/ZIP/manifest checks) from actual 16 KiB runtime and Play requirements. Legacy RC5 stays immutable; do not uninstall existing Test data.

## 1.6.0-rc.5 candidate: service handovers, district accident and release evidence

- Complete the existing playable service loops at the visible gameplay layer, not by a state-only message: actual receiving staff and patient load/unload, observable fire response, live station dispatch and safe doors. Keep modeled response non-graphic and readily testable.
- Verify new district ДТП presents the same two genuine cars through event, radio, journal and cleanup; all previously scoped population, traffic, jobs and saves stay intact.
- [Google Play readiness](docs/GOOGLE_PLAY_READINESS.md) is separate from an Android Test APK. Before official release, validate API target/AAB, true 16 KiB packaging, production signing, privacy/data safety/rating and real device tests. No automatic advance to production.

## 1.6.0-rc.4 candidate: whole-game regression and city services

- Native audit covers all four jobs, live traffic, social/police dispatch, save and economy, controls and actual siren output. Added three real interiors, fuel and map counters, and fixed verified state bugs. See [the coverage matrix](docs/FULL_GAME_AUDIT_QA.md).
- Before stable: verify in-place update and retained progress on physical Android, run the complete job/shop/empty fuel/room checklist, confirm audible sirens and visible lenses across mobile quality settings, and check crowded-city frame pacing and heat during a 20–30 min play session.
- Carryover: property ownership, detailed clinical gameplay and new professions are outside the candidate. Running police dispatch/short-lived street events and reserve runs intentionally restart at safe states, not mid-animation.

## 1.5 candidate: social city and police contacts

Android Test 1.6.0-rc.2: [district events, routed assistance and siren/yield acceptance](docs/INCIDENTS_AND_RESPONSE_QA.md). New interior, fuel, equipment and spending work remains staged separately.

Android Test 1.6.0-rc.1: see [street, parking and radio QA](docs/STREETS_AND_RADIO_QA.md). This candidate covers priorities 1–3 only; broader city and service expansion is still tracked separately.

- Preserve the original traffic and employment work; verify all new states, roster, visual cues, journal and optional calls on a real phone before stable consideration.
- Complete in-place update and a 20–30 minute evening session through busy zones; flag thermal or control concerns. No new professions or detailed social simulations.

## 1.4 candidate: jobs, rank and purchases

- Real work posts and location-based hiring/resignation replace the earlier selection room. Completed work, economy, rank and jobs persist.
- Start physical acceptance: update over 1.3, play through all four work loops including two changes, spend and park a personal car, and time a realistic city session with low mobile settings.
- No property buying, complex medicine or fire dynamics in this candidate.

## 1.3 candidate: playable profession roster

- Four independent entries from the new game selector; no compulsory police work. Safe switch between completed jobs, preserved saved playing role and police progression.
- Render actual profession uniforms and vehicles; validate physical Android in-place upgrade, safe areas, dark readability and sustained frame pacing.
- Facility ownership, hired AI staff and a whole-economy mode are not part of this candidate.

## 1.2 candidate: working city services

- Taxi offers continue until the player returns the cab; police and off-duty work no longer overlap.
- The new hospital and Fire Depot No. 2 both have a vehicle checkout, a playable repeatable dispatch and handback.
- Next gate: install over 1.1.0-rc.1 on a physical phone, verify existing profile and three work loops, then check evening clarity/frame pacing over a real session. No building-purchase system or hired AI staff is included.

# Roadmap
- 0.12.0 expanded city verified artifact and merged source.
- 0.13.0 intelligent traffic and road contrast verified artifact and merged source.
- 0.13.1 verified Android artifact; owner confirms stability.
- 0.13.2 published Android; owner reported trapped-car and tablet issues.
- 0.13.3 published with stable test certificate; phone acceptance pending.
- 0.14.0 police operations published; device acceptance pending.
- 0.15.0 living city: medical/fire response, priority and expanded dispatcher candidate; multi-vehicle incidents, ambient patrols, roadworks and richer behavior follow in additional batches.
- 0.15.1 multi-vehicle dispatch scenes and temporary roadwork obstruction candidate; physical crash dynamics and ambient patrols remain open.
- 0.15.2 ambient independent patrols, bounded driver profiles and incident detours candidate.
- 0.15.3 pedestrian priority and integrated Living City regression (combined final stability batch), CI pending.
- 0.16.0 career economy: quality assignments, optional bonuses and personal wallet history candidate; further career expansion after acceptance.
- 0.16.3 combined career expansion (0.16.1–0.16.3): awards, stats, specializations, fleet and upgrades candidate.
- 0.17.0 realistic experience candidate: arcade dynamics, patrol animations, original motion audio, lights, camera and rain. Full suspension/crash physics and custom vehicle geometry remain future enhancements.
- 0.18.0 Citizen Interaction & Career candidate (owner prioritized citizen checks): citizen contact, database, specialty queue and uniform improvements.
- 0.18.1 mandatory stability gate: handling, citywide night light, vegetation and dispatch depth. Owner phone acceptance required before expansion.
- 0.18.2 shared arrears and backup, requested by owner; mandatory stability acceptance remains open.
- 0.18.3 fast patrol, reputation and simplified dispatch candidate; physical prisoner transport is the next integration stage.
- 0.18.4 personal custody, optional station autopilot, intake and journal. Device acceptance, physical NPC transport and door animation remain open.
- 0.18.5 station route in traffic, fixes for queueing with the siren and rear clearance. Verify in-place update and real Android performance next.
- 0.18.6 animated doors, two independent patrols for transport, a waiting list and live journal. Next check update compatibility and smoothness on Android, especially around blocked curbs.
- Expanded map, personal economy, command and richer citizen events follow after stability acceptance.
- 0.19.0 coordinated crossings, autopilot wait messages, rendering and traffic optimization. Local signed Android Test build verified.
- 0.19.1 candidate for device feedback and frame pacing. Check long shifts and route delays in rain before expanding the city.
- 0.20.0 driving console, signed local test delivery; physical device acceptance remained open.
- 0.21.0 Android stability candidate: frame budget, render work, application lifecycle, prior-save compatibility and full-traffic regression. Physical device acceptance required before expansion.
- 0.22.0 Batch 22-A driving stability correction after owner reported freezes during v0.21.0 driving; signed test candidate and physical acceptance gate.
- Batch 22-B expands city and districts only after 22-A owner-device acceptance (7×5 grid, 48/34 cap).
- 0.23.0 additional dispatch and citizen scenarios.
- 0.24.0 police crew command.
- 0.24.2 verified Android Test artifact; physical acceptance open.
- 0.24.3 traffic hot-path source candidate; native smoke, Android build and device profiling pending.
- 0.25.0 expanded fictional personal economy.
- 1.0.0 validated release.

- 0.26.0 combines 0.25 crew dispatch priority/recall/arrival accountability with 0.26 motorist priority-rule regression; Android device acceptance and advanced chase behaviors remain open.

- 0.28.0 integrates 0.27 pursuit behavior profiles and 0.28 one-at-a-time autonomous patrol investigations; physical Android approval and coordinated AI roadblocks are later gates.

- 1.0.0-rc.1: freeze on source from 0.29; Android Test candidate, update-in-place and real-phone acceptance before stable.
- 1.0.0-rc.2: genuine left-turn clearance and live flow regression; physical device acceptance still required.

- Isolated 1.1.0-rc.1 preview: playable evening taxi/depot, three completed rides per evening round, Amber Passage. Validate on Android before extending into an owned fleet or additional service buildings.
