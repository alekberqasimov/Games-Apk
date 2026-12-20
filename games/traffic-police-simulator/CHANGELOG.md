## 1.7.0-rc.6 · Снаряжение и экипировка в городе

Добавлены пять игровых предметов, выбор без применения, отдельные прицел/действие/перезарядка, патроны по типу, магазин и два ролевых шкафчика. При уходе со смены возвращается выданный комплект, личный сохраняется. Поддержаны прежние сохранения, повторный жест покупки и восстановление после временного отказа записи. Исходные рация, регулировочный жезл и кабина остаются на месте. Подробности: [RC6](docs/RC176_EQUIPMENT_RU.md).

---

# Traffic Police 1.7.0-rc.5 · Локальный кандидат

Один вход «Вызов», принять/пропустить внутри рации, не назначенные дела отдельно. Восемь штатных районных маршрутов обычных экипажей. Кабина RC10 и разделение фонового экипажа из RC4 сохранены.

---

# 1.7.0-rc.4 · Перекрёстки и рация

Передача по рации освобождает игрока сразу после принятого назначения: независимый билет резерва остаётся маршрутизируемым; помощь к своей позиции возвращает управление, не забирает дело и не дублирует экипаж.

Видимый центр регулирования, короткая пешая цель, явная отмена выезда к пробке, подтверждение показанного вызова отдельным касанием, русские подписи уже существующего оснащения.

---

## 1.7.0-rc.3 (Android Test)

- One genuine voluntary civilian offer for a used unbranded Kedr T near the market: walk over off duty, inspect, review exact terms, confirm separately.
- Real cost through the existing wallet, an owned car and independent fuel in the existing garage, and a durable receipt.
- No money, ownership or tank change if the bay is blocked, the balance is inadequate, or the atomic save fails. No duplicated purchase after a restart.

## 1.7.0-rc.2 (Android Test)

- On foot, the minimap moves to the upper left and one compact equipment panel sits at the upper right.
- Selecting an available existing tool highlights it, without activating it. «İstifadə et» remains a separate action routed to the original control.
- Existing item eligibility, cockpit, settings, world actions and saved data are unchanged.

## 1.7.0-rc.1 (Android Test)

- New ordinary dispatch, Lost Cargo: a real stopped driver and two distinct items. Both must be reached on foot, cleared separately, and confirmed before the lane returns to normal.
- Completed calls expose the actual experience, reputation, rank change, and bonus credited at shift settlement. Journal totals remain available. The existing profile retains each receipt and prevents replay.
- Preserves the RC12 walking HUD and RC10 driving cockpit, the Test package/signer, compatibility with existing saves, and remaining roles/calls.

## 1.6.0-rc.12 (Android Test)

- Restored the RC10 driving cockpit; changed only on-foot guidance, contextual controls and markers.
- Compact task card and own next action; actual work desk/shift/vehicle/call change the content. An available door, patrol car or citizen uses the same existing action in a larger thumb target.
- Moved the walking radio below the minimap and kept the focused dispatcher and optional crew section. Modal screens, driving and idle free-roam do not retain the briefing.

## 1.6.0-rc.11 (Android Test)

- Contextual first-work guidance and map destination, including actual nearby hire/shift/vehicle actions.
- Police dispatcher presented before secondary crew controls, without changing the two-tap offer/accept semantics.
- Separate service and vehicle shortcut groups, secondary switches under «Пульт», and a low live speed/RPM/fuel/gear cluster. Pedal response, steering choices and saved preferences are preserved.
- Added a native touch regression for the first shift and cockpit; expanded safe-area and crew controls assertions.

## 1.6.0-rc.10 (Android Test, code 68) · Contextual walking HUD

- Collapsed six secondary settings into one button; reopening the radio or entering the cab closes it.
- Hid the citizen control when there is nobody to talk to. The radio and nearby vehicle and building controls stay independent.
- Restored ownership of view and center controls in the cab after the walking HUD transition.
- Added 96-layout walking touch regression and kept the 144 driving layouts.

## 1.6.0-rc.9 (Android Test, code 67) · Player-path fixes

- Fixed an active HUD refresh swallowing the mouse release for service checkout, doors, radio and shift controls. Disabled and modal controls still cannot act.
- «Завершить смену» is only available at your own active service base. No bay alignment, handback or crew waiting is required. Stop to close from a cab; stepping out while stopped still works elsewhere, and resignation remains separate. Fixed an invisible on-foot button after leaving through driving settings.
- Dispatcher requests present a clear live offer and acceptance action without forcing a reopen. Closing the radio restores the correct controls immediately. A stale off-duty action cannot accept new police work.
- A traffic stop no longer freezes a vehicle in the middle of a junction connector. An abandoned or ownerless stationary car resumes on its own road/pose without dropping active claims or flushing lawful traffic queues.
- Tight interior doorways temporarily switch the camera to eye height only when geometry would obscure the view with the player's own back. The chosen view returns when there is clearance.

## 1.6.0-rc.8 (Android Test, code 66) · Roadside fuel and Lantern Garden

- Added a separately requested mobile fuel delivery for a genuinely stranded vehicle. A utility crew travels from the service apron on the live road graph, pulls clear of traffic and delivers to the same stopped vehicle. No charge before a completed delivery. The emergency Settings refill remains a separate and limited fallback.
- Opened a second walking park in the east business district, with benches, planted areas, visible local civilian groups and separate day/night cues. The established west park and city activity, street/traffic/crossing budgets and prior social cases are preserved.
- Kept RC7 duty/return/handoff, legacy migration and the Test signer. See the native, visual and APK verification evidence in the candidate branch. Physical device acceptance and Google Play release remain open.

## 1.6.0-rc.7 (Android Test, code 65) · Duty and recovery

- Separate a stopped quick exit from formal garage handback. Police, EMS and fire can step out immediately and resume the same checked-out car and job, without requiring a parking bay.
- End duty on the spot without waiting for reserve crews or a garage route. Keep already earned work exactly once; unfinished jobs end quietly, without an invented completion or penalty. Resignation is a distinct confirmed action.
- Real radio reasons for ineligible actions; acceptance, assistance and own-case handoff separated. Dispatch a physical crew to the accepted case; police logs it neutrally, EMS takes the same patient to reception, fire completes the primary smoke source. A failed/restarted crew does not fake a successful handoff, grant a double payment, or keep the player's task locked.
- Literal zero-fuel cases support paid pumps at eligible marked positions and an explicit 2 L in-seat reserve from driving settings. Bounded/paid and persistent anti-abuse with one cashless fallback, preserves independent private tanks/parts and ongoing jobs.
- Five existing park/market/stop/alley/courtyard venues now have visually distinct local group routines on the same 30 social actors, with no new traffic or automated guilt.
- Retain garage, police specialization, manual graphics, performance parity, measured siren audio/roof flash, save and exact same-key Android static gates. Physical Android remains pending.

## 1.6.0-rc.6 (Android Test, code 64) · Choice stays with the player

- Fixed the Android startup/resume policy that forced a low session limit and collapsed normal Low into Ultra Low. Manual default is honored and persisted. Adaptive is a separate opt-in with explicit Low or Medium floor; it never selects Ultra Low.
- Cut CPU work in matched traffic-signal rendering and persistent pedestrian broad-phase memberships, keeping exact crossing and traffic behavior. Reported timings are subsystem A/B measurements, not claims about whole-game Android FPS or heat.
- Added the physical «Маяк» catalog with five fictional models and up to 20 owned vehicles. Buy without selling, select one independent live car, deliver to a clear bay, upgrade or resell with confirmation, and maintain independent tanks, parts, legal parking and exact paid receipts. Older personal hatchbacks migrate without a new charge.
- Added real specialty radio work for Traffic, Response and Intercept using existing lawful success paths and capped premiums at regular shift settlement, without changing general work or historic pay. Seven police choices show speed/acceleration in their existing rank-based garage.
- Tests use pinned Godot 4.8/Android tools, verify actual target/min SDK, both arm64 ELF/native ZIP offsets, same signer and byte-equivalent publication. Android 5/6 remain on RC5. Device compatibility and Play publication are separate, not inferred from static 16 KiB verification.

## 1.6.0-rc.5 (Android Test, code 63) · Complete visible dispatch loops

- The second EMS crew now walks to, carries, loads, transports and delivers the same second patient prop at a marked hospital handover. Only actual hospital acceptance closes the route; timeouts and restarts cannot fake completion or pay, and repeated requests cannot duplicate a result.
- Fire reserves visibly work on either the secondary source or the main source, rather than only clearing a prop and advancing a counter; help never completes the player's job or creates extra wages/XP. Fixed a reproducible reserve turn deadlock by blending only its first steering sample while keeping collision checks.
- Added an actual live in-world police dispatch board, bounded recent persisted history without protected hints, and a short clear entry/exit transition with exact same-door return at all three interiors.
- Added one rare compact two-car district ДТП using two distinct existing vehicles, damage indicators, an off-lane witness and a passing lane. Real in-world police call can claim those two vehicles; expiry and closure clean up without duplicate payouts.
- Retained every RC4 gate plus new real road/touch/persistence/incident and rendered board/door checks. Added a generated app/ABI/alignment report and official Play preparation checklist. No production package signing, AAB, Play submission or on-device thermal verification.

## 1.6.0-rc.4 (Android Test, code 62) · Whole-game audit and city services

- Opened the police station, hospital and fire depot as walkable rooms with four workers each, same-door return and contextual interactions. The hospital has four occupied beds; police has a live report, without extra promotion hurdles or payouts.
- Added three actual fueling forecourts; occupied cab/vehicle, correct pump pose, stopped speed and wallet authorization apply. Each supported vehicle keeps its own tank. Empty vehicles stop; the player can leave them, get a limited reserve under the recovery rules or still return an exactly parked fleet vehicle.
- Added a deliberately fictional, police-duty light marker and replenishment at a map counter: finite charges, line-of-sight, visible reactions, no damage and no automatic detention. An inappropriate use is logged and costs reputation.
- Fixed a failed EMS tow leaving a freed traffic obstacle, exact public bay losing a correctly parked personal car during reload, and ambient patrol double-assignment/route overwrite during custody or escort. Added backup/recovery for interrupted saves and prevented repeated loads duplicating case history.
- Preserved real road, taxi, social, police and HUD regressions plus measured siren audio/pixel gates. Added direct entry-point regressions and interior renders. Phone performance is not signed off.

# 1.5.0-rc.2 • Park and plaza camera clearance (Android Test)

## 1.6.0-rc.3 (Android Test, code 61)

- Raised and widened role-colored roof lenses above finished EMS, fire and patrol bodies. Unshaded lenses remain visible without dynamic lighting.
- Clarified service HUD availability and made the player’s siren directly audible in both views; kept adjustable, directional dispatched sirens and saved mute.
- Added measured mixer and daytime rendered-pixel gates; no unrelated gameplay changes.


## 1.6.0-rc.2 (Android Test, code 60)

- Added finite district queues, market/stop and alley gatherings, and a moving police patrol event.
- Added reserve commands for approach, case, foot detail, towing and fire supplies; real street routing, work, return, fault status and delivery-only custody credit.
- Added timed sirens and adjustable saved volume for police, EMS and fire. Enabled safe gradual yielding only when the lateral corridor is free.
- Retained the RC1 geometry/parking, prior role/economy/save and social/traffic gates. Interiors, paid fuel, weapons and new spending deferred.


## 1.6.0-rc.1 (Android Test, code 59)

- Outdoor walls and posts now stop feet and vehicles; the marked courtyard arch and street furniture routes remain traversable.
- Six destinations gain 12 marked bays; handback checks the full parked, nearly parallel footprint. Legal parking for personal transport remains available.
- Police, ambulance and fire have an on-shift radio with dispatcher actions and a persisted log. Each can request its own visible reserve for a matching call; real road junctions and blockage apply.
- Added geometry, role radio and old-profile regression gates. No changes to published builds or production signing. Priorities 4 and 6–10 and general crew support are deferred.


- The follow camera can enter the same open park/plaza areas as players, instead of collapsing to the character when the ground is outside the street corridor.
- Verify three park locations viewed from four headings; preserve the full social/crew/employment and Android Test identity gates. New test code 58.

# 1.5.0-rc.1 • Social plazas and evidence-based police work

- Five zones, six individually defined places per zone, sitting/sleeping/talking poses and time-aware activity. Distinct sheltered residents are typically clean, never automatic suspects.
- Optional contact, confirmed identity/condition and in-game decisions now extend to plaza guests and existing walkers. Journal keeps verified checks and resulting sanctions; includes drivers, preserves old custody and ranks. Physical on-foot pursuit/capture and non-graphic push reactions.
- Six optional social dispatches come from existing people and marketplace activity, with an actual location, routing and per-zone cooldown. Old roadway jobs and 1.4 employment retained. Android Test code 57 and additional native/live render checks.

# 1.4.0-rc.1 • World employment, automatic ranks and useful purchases

- Removed the profession picker. Hire or resign at the current employer's desk, not remotely. New profiles start without employment and can move freely. Active jobs and service vehicles must be returned cleanly.
- Fixed the threshold promotion bug; rank preserves previously earned tiers and recalculates after XP/rep events and migration. Salary and quality premium follow the rank used when starting a shift.
- Added staffed-style functional work kiosks, common workshop, a driveable/parkable personal hatchback, mechanical upgrades, and distinct EMS and fire payouts. Once purchased, upgrade flags and personal parking survive restarts.
- Migrated profession selection to a versioned job profile. Added real fresh-launch and employment regressions for every role. Signed Android Test Code 56, separate from stable/production.

# 1.3.0-rc.1 • Choose Police, Taxi, EMS or Fire (Android Test)

- Added a native profession selector on fresh launch and a safe in-world switch. Each starts independently at its base, with its own outfit, vehicle and dispatch types.
- Freeze the police career while playing another profession. Preserve saved progression, earnings and valid roles/jobs from earlier saves. Switching does not discard a live trip or open case.
- Updated model silhouettes and gear for all roles, with individual headwear and chest/back markings, added vehicle coachwork/bumper/lamp geometry and rescue-vehicle paneling. Retained existing physics and city budget.
- Verify all four fresh launch options, switch, restart, touch, real routes, rendered character/vehicle views and signed Android Test v55.

# 1.2.0-rc.1 • Unlimited taxi, ambulance and fire service (Android Test)

- Removed the three-ride limit; the initial five taxi routes continue into a deterministic rotation of 20 directed pairs. New offers, price receipts and active stage survive saves without duplicate payouts. Abandoning a carried passenger requires confirmation and does not pay.
- Removed the police-shift pause shortcut. UI, handlers, loaded state and payout paths all enforce off-duty work and a single checked-out vehicle.
- Opened the city hospital and Fire Depot No. 2. Added physician transport and fire-crew game loops (patient pickup and handoff; a timed smoke response), distinct playable vehicles, map markers and batched night frontages.
- Android Test versionCode 54. No public stable tag. Continues original and real-route CI tests, with additional photos from the actual game and a same-key APK verification.

# 1.1.0-rc.1 • Evening taxi and Amber Passage (Android Test)

- Separate branch off RC2: one optional after-hours civilian job, a working taxi depot and a different night streetscape; police scenarios and the regulator/radio fixes retained.
- Five routes, safe roadside handover, passengers, fixed visible fares, wallet receipts, saved earnings and role. Stops reject movement or a distant curb. No income for waiting or for pausing a police shift.
- Static/batched city facades, original yellow taxi, map symbol, functional clock and game-captured night preview. No added traffic load or dynamic lights.
- New touchscreen/navigation/save regressions and preview/compiled-resource checks. Version code 53; public test identity only.

# 1.0.0-rc.2 — Correct regulator clearance, 2026-12-18

- Apply protected left turns only at the manually controlled junction; restore the original curves after any vehicle already crossing clears its reservation. Unattended routes, lane IDs, priorities, career and save data are unchanged.
- Added an exact swept-rectangle check for every road connector, plus a live queued intersection, phase switching, car throughput and return-to-automatic smoke test. Test package code 52.

# 1.0.0-rc.1 — Android Test release candidate, 2026-12-18

- Fixed touch scrolling in the radio and prevented clipped rows, cancellations or swipe releases from sending hidden commands.
- Added a viewport-input regression verifying real selection, scrolling, single dispatch, crew motion and close.
- Fixed stale Android version/filename and target branch configuration. Preflight rejects duplicate version codes and manual official release of an RC. No changes to saved progress, package or signer.
- Preserved existing traffic, career, pursuit and device QA gates. This is not a stable device release.

## v0.28.0 — combined v0.27 and v0.28 source update
- v0.27: three resistance profiles for traffic pursuits based on civilian profile flags; preserve existing five-second backup and immediate safe capture at close proximity.
- v0.28: autonomous evidence-based road enforcement with at most one live case, a 55-second scan budget and existing police vehicles. Police radio shows ongoing autonomous stops and total results, plus a lieutenant-ranked toggle.
- Preserved existing manual backup, custody, route network, collision and test fixtures. Native regression covers pursuit compliance and candidate guards. Real-phone QA and advanced roadblock/foot arrest animations remain future work.

## v0.26.0 - combined v0.25/v0.26 crew and intelligent-driver batch
- Radio menu lifecycle and live squad status: fixed close-radio behavior when requesting an incident or congestion job; selected patrol preferred but fallback to any free one, and dispatch counters for completion/failed/recall.
- Job cancellation no longer changes the timestamp and waits for update; it restores assignments immediately and releases frozen incident targets.
- Existing oncoming traffic stop, controlled offset yielding on siren, junction ownership and manual regulation were preserved rather than widening risk-prone driver AI physics.
- Native `CREW_DRIVER_026_SMOKE_OK` verifies fallback, arrival, recall and no red-light running by police; full Godot and Android release gates required.
- Limitations: complex prisoner delivery, high-speed pursuits and physical smartphone interactions remain open for device validation.

## 0.24.3 source candidate · traffic hot paths
Test code 46. Single-pass directional queue snapshot, per-tick junction signal masks, reused traffic scratch arrays and queue/signal equivalence smoke. Physics, game rules, prior package IDs and saves unchanged. Pedestrian crossing clearance now reuses the current spatial grid and a tighter point-query radius; exact checks and full-scan fallback retained. Added native equivalence smoke. Android Test build authorized; no measured FPS claim.

## 0.22.0 candidate · 22-A driving stability
Code 40. Owner feedback: stutter/freeze during driving. Android starts with session-only Low/30 target; prior preferred quality retained, manual quality selection resets cap. Optional rear view (Android default off), reduced mirror workload, same routing with cached lane choices and parent traversal, new route-equivalence and manual-drive soak checks. City expansion deferred pending physical acceptance. No NPC increase.

## 0.21.0 candidate · Android stability
Code 39. Reuse the traffic grid for exact pedestrian footprint queries. In Android, lower effective visual quality only after sustained overload; retain preferred quality in the profile. Reduce redundant visual work in lower profiles, rear view, rain, hidden tablet and daytime lights. Pause/resume releases touches and prevents background simulation; existing manual, assisted driving, and custody behavior retain the same physics. Android workflow version metadata and artifact gates now match 0.21.0. Device acceptance remains open.

## 0.20.0
Animated pedals, drive console, transmission, signals, rear view, adjustable controls and safe-area layout. Added touch regression suite. Android Test code 38.

# Changelog

## 0.19.0 · City traffic and performance
Code 36. Two pedestrian tracks share a crossing window. The final walker releases the junction. Autopilot explains delays and displays a signal countdown. Fixed signal parts and road markings now use 100 local groups for 600 pieces. The traffic loop reuses checked transforms, updates changed spatial memberships and checks nearby walkers. New tests exercise both 20 and 60 simulation steps per second.

## 0.18.6 · Patrol doors and crew transport
Code 35. All three fleet bodies and both city patrols have animated doors. After a field handoff, a crew boards the passenger and drives to the station under normal traffic rules. A queue, yellow markers and live journal entries track overlapping cases. Active transfers resume after a reload. Completed and older handoffs stay closed. The Android workflow checks the three-case queue, all twelve player door hinges and the compiled vehicle and crew scripts.

## 0.18.5 · Traffic and station delivery
Code 34. The vehicle behind the patrol now leaves space for turning. A lead car can clear the patrol lane through an available junction while the siren is running. Four traffic scenarios check the station route, manual takeover, collisions, end speed, junction release and intake. The intake countdown only appears on the action button. The entry action is hidden until boarding.

## 0.18.4 — Arrest & Transport
Optional personal custody with restraint/resistance, boarding, station intake, persisted pending case and detention journal. Existing five-second backup remains available. +5 reputation for correct station delivery; no duplicate completion. Code 33. Added an optional route to the station, walking animation and actual delivery points in the journal. Fixed the tablet button bounds, duplicate occupants on reload and stale hidden pedestrian collisions. The Android workflow checks both the APK and a single-file ZIP.

## 0.18.3 candidate — Fast Patrol & Reputation
Five-second support and service waits, fast dispatch availability, close-range pursuit capture without siren on foot or by car, classification-specific reputation 2/4/7/12 with +15 for detention and +3 for debt recovery. Per-shift persisted deduplication, reputation changes in journal, code 32. Dispatch now has one context-specific action after inspection; ДТП is one family with actual scene participant count, no duplicate classification quiz. Physical transport remains open; CI pending.

## 0.18.2 candidate — Arrears & Backup
Persistent shared arrears and separate collection receipts, collection journal, 10-second scripted field handoff for citizens and stopped drivers, 20-second pursuit support with traffic-dependent responding vehicle. New fines add debt, debt alone never authorizes detention, no personal income from receipts. Code 31; CI pending.

## 0.18.1 candidate — Stability & Scenario Depth
Owner-reported steering, night illumination and tree placement fixes; turn-aware gas, pooled citywide street lights, validated vegetation, distinct seven-call procedures and mandatory response choices with specialty-weighted rotation. Retained existing map, collision checks, five-second service and save format. Code 30; native/Android CI pending.

## 0.18.0 candidate — Citizen Interaction & Career
Voluntary sidewalk citizen contact, local identity documents and wanted lookup, evidence-gated outcomes, per-shift history and role exchange, next-shift specialty selection, four uniforms and differentiated shoulder insignia. Code 29; CI pending. Map expansion and personal economy deferred to next packages.

## 0.17.0 candidate
Bounded manual steering/acceleration, animated patrol wheels, visual body lean, brake and reverse lamps, procedural motion/traffic/contact audio, bounded night beacon, dynamic FOV and speed-sensitive rain. Code 28, native/Android CI pending.

## 0.16.3 combined candidate (0.16.1–0.16.3)
Six permanent awards and one-time premiums, service statistics, four specializations with gated next-shift allowances and tasks, six fleet variants and four upgrades, finance/awards/specialization screens, legacy compatibility. Code 27. CI pending.

## 0.16.0 candidate
Rotating shift assignments and quality bonuses, wallet transaction journal and finance tablet view, legacy save continuity and guarded upgrade spending. Code 26; CI pending.

## 0.15.3 candidate
Pedestrian profiles, weather pace, emergency crossing deferral, opposing emergency response and integrated city regression. Code 25; combines planned 0.15.4 stability batch. CI pending.

## 0.15.2 candidate
Autonomous police patrols (two of 48 traffic slots), three bounded driver styles, active-incident junction detours, blue map markers. Code 24. CI pending.

## 0.15.1 candidate
Two-car dispatch scenes and temporary roadwork obstruction. Seven report options; coordinated cleanup, participant journal, no traffic teleport. Code 23; CI pending.

## 0.15.0 candidate
Five calls, priority levels, ambulance and fire unit, early response and emergency yielding, new scene markers and report layout. Existing five-second report completion retained. Code 22, fixed test signer. CI pending.

## 0.14.0 candidate
Nearby target cycling, observed traffic radar and selectable detailed protocol journal; backward-compatible snapshots. Code 21, stable test signer. CI and phone acceptance pending.

## 0.13.3 candidate
Explicit local lane recovery for boxed-in patrols. New two-column evidence workspace, direct filters and case summary. Android CI and owner acceptance pending.

## 0.13.2 candidate
Reverse contact recovery, beacon priority expansion and redesigned field tablet with evidence filtering and selectable confirmed charges. Owner confirmed v0.13.1 stable. Native CI and phone acceptance pending.

## 0.13.1 candidate
Performance/stability: live lane/cell broad phase, exact collision fallback, pedestrian prefilter, route caching, immutable vehicle-part batching, distant detail LOD, lighter shadows/sky and Android rendering scale. Preserve road contrast, 48 cars, and full prior gameplay. Measured native work-count gates and diagnostics.

## 0.13.0 verified artifact
Fixed white asphalt overwrite, glare and road paint depth/contrast. Three quality-profile comparison captures and wet High. Guarded mid-block NPC lane change, dual-lane occupancy, dynamic spacing, rush-hour speed, signal material caching. Existing enforcement preserved.

## 0.12.0 verified artifact
Expanded 5x5 connected city, 96 directed lanes including 16 additional lanes on two four-lane avenues, four distinct districts, 48 civilian vehicles, 34 pedestrians, shared bounds/minimap/connector geometry, native geometry and long-route tests, publication rebase retry.

## 0.11.0 verified artifact delivered
Five-second dispatch service and guarded siren priority; accelerated day/night, weather selection and persistence, rain/fog, headlight control, street lighting, wet-road arcade handling, conservative navigation/traffic speeds, native tests and three rendered previews.

## 0.10.1 verified published
Walkable station, interaction zones, uniform vest and rank marks, physical routed backup/tow, arrival-gated virtual transfer, regressions and previews.

## 0.10.0 verified published
Station exterior, local garage, three rank-gated models, wallet-funded engine/brake upgrades, 15-step career, old-tier migration, native regressions and screenshots.

## 0.9.1 verified published
Selectable joystick/arrows/steering wheel, persisted mode, mission navigation assist, route minimap, continuous graph travel, manual takeover, route and input regressions, two previews.

## 0.9.0 verified published
Eight-minute shifts, six ranks, XP/reputation, one-time wages, quality premium and call reward settlement, wallet, statement history, career UI, persistence and regressions.

## 0.8.1 verified published
Four-tab tablet, expanded fictional database, 20 citations, exclusive licence status, paginated catalogue, plate history, prior debt separated, regressions and previews.

## 0.8.0 verified published
Periodic/manual dispatch, staged collision and breakdown, assistance, actual incident locations/props, timer, classification, virtual service, separate bonuses and saved call history, native smoke and preview.

## 0.7.0 verified published
Pursuit and surrender, radio backup, fictional records, refusal citation, detention and virtual impound, journal counters and native regressions.

## 0.6.0
Verified living city APK and ZIP, pedestrians, red-light evidence, warnings and siren yielding.

## 0.5.1
Verified connected city, immediate stop, inspection tablet and fines.

## 0.5.0
Failed import, superseded.

## 0.1–0.4.0
Verified prior builds; v0.4.0 owner-tested.


### v0.13.3 publication control
Owner-approved stable public test signer, independent test package and direct APK publication. Separate protected official release channel, certificate continuity and version-code checks; first test install creates a separate save profile.
