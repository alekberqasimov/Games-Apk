# Traffic Police 1.7.0-rc.8 · магазин оружия и городские NPC

Локальный Android Test, код 78 от опубликованного RC6. В штатном городе отдельный магазин с вывеской, двумя группами из трёх разных моделей, отдельным ПП и запасами. Выданное остаётся после смены, перезапуска и снимается только при реальном выходе из полиции. Два NPC в одном городском эпизоде самостоятельно действуют друг на друга и покидают сцену; обычное задание игрока не меняется. [Где искать и как проверить](docs/RC178_ARMORY_CITY_RU.md). Физический телефон и публикация этим статусом не подтверждены.

---

# 1.7.0-rc.6 · Игровое снаряжение

Кандидат Android Test, код 76. Снаряжение существует в основной сцене города: пять ресурсов, отдельные магазин/выдача, личные и сменные запасы, прицельный режим на ПК и телефоне, заглушка алкотестера. Касание иконки выбирает, отдельная кнопка применяет. Расчёты используют единственный действующий кошелёк и профиль. Только помеченные виртуальные объекты реагируют; физический Android не проверен. [Как пользоваться, структура и границы](docs/RC176_EQUIPMENT_RU.md).

---

# Traffic Police 1.7.0-rc.5 · Рация и обычный патруль

Локальный Android Test, code 75. Диспетчер показывает одно текущее предложение; очередь не спорит с ним. Обычные патрульные машины разделены по районам; фоновые выезды резервов и работа игрока из RC4 сохраняются. [Воспроизведение, регрессии и границы](docs/RC4_RADIO_SINGLE_OFFER_RU.md). Не опубликовано и не проверено на физическом Android.

---

# Traffic Police 1.7.0-rc.4 · Проверка игрового цикла

Вызов после радио-подтверждения принадлежит реальному экипажу, а не игроку. Можно немедленно принять №2, пока машина по №1 ещё на месте; поздние успех/таймаут не закрывают №2.

Локальный Android Test-кандидат, code 74. На смене круг виден до начала регулирования; назначенный выезд сохраняется до нужного перекрёстка либо явной отмены. Основная команда рации проверяет состояние конкретного вызова между нажатием и отпусканием. Кабину и игровые механики оружия не меняли. [Подробный аудит и проверки](docs/RC174_PLAYABILITY_RU.md). Нативная сцена проверена, реальный телефон и Play отдельно.

---

# Traffic Police 1.7.0-rc.3 · A private car at the market

Android Test candidate code 73 based on published RC2 (2fb925a656e478988edd3e742d232eea2ae3db9b). An off-duty player can approach a willing civilian at the existing market parking, inspect a real parked Kedr T, see its running condition, 17 L of fuel and price (195 game AZN), then explicitly confirm. The original wallet and garage record one atomic purchase, a receipt and the fuel of the same drivable car. Unavailable parking, insufficient funds and a failed save do not charge or transfer anything. The one listing stays closed after payment, including after relaunch.

Existing cockpit, field HUD, equipment and RC1 dispatch are retained. Godot touches, purchase, cancellation, disk-error rollback, relaunch, actual driving and parking are covered locally. The player’s phone and Play release are not verified. [Market acceptance](docs/RC173_PRIVATE_CAR_QA.md).

---

# Traffic Police 1.7.0-rc.2 · On-foot equipment selection (stage 01)

Android Test candidate code 72, based on published RC1 (48105e62d94c84a4f1746a16aa672ffc78e7c854). The on-foot minimap is in the upper left. Existing available tools use one panel in the upper right; touching a tile selects and highlights it, while the separate «İstifadə et» button invokes its original control. An unowned, currently unavailable or disabled item cannot be selected. The panel hides in a vehicle, settings, radio or other modal, and discards the old selection. No new equipment, aim or game action, and no changes to the cockpit or career scenario.

Godot 4.8 verified genuine touch, 16 safe-area layouts and no overlap with the current objective, original radar and radio. Physical Android, visual-on-device and production are separate gates. [Stage 01 acceptance](docs/RC172_FIELD_EQUIPMENT_QA.md).

---

# Traffic Police 1.7.0-rc.1 · Patrol dispatch and career

Android Test candidate, code 71, based on published RC12 (2cffdd6171c7f0457b545d3b62e37492de86b53f). An ordinary patrol call, Lost Cargo, only appears where both items can be reached. Accept via radio, find two actual marked objects, remove each in order, and confirm the roadway is reopened. Completion leaves the original driver in the city and records one result.

The journal and Career show the actual experience, reputation, promotion and shift bonus. A separate settlement displays the calls completed and the payout booked. Partial cancellation has no reward; save and restart retain completed credit without duplicates. The cabin and walking HUD layouts are unchanged.

Native Godot 4.8: end-to-end touch, walking to the second item, early-action gating, cancel/reload and paid shift after reload; RC12-created legacy profile loads with its stored settings. Existing render/device/Play claims are separate; physical Android remains pending. [Acceptance](docs/RC170_PATROL_DISPATCH_QA.md).

---

# Traffic Police 1.6.0-rc.12 · Outdoor patrol HUD

New Android Test candidate, code 70. The RC10 driving console source and standard geometry tests are restored unchanged; the RC12 changes are on foot. A small upper-left objective gives the next action, a subdued marker points at the actual destination, and the current usable action occupies the lower right. A small radio stays beside the minimap; walking, job, door, citizen, incident and vehicle actions use the existing game. Ordinary free-roam and open menus do not carry the objective card.

Native Godot 4.8 tests cover the first shift and live touch on desk, shift, vehicle, radio, door and citizen; 144 driving and 96 walking layouts; scope of Android checks is recorded separately. No personal phone test or public release. No save schema changes or automatic employment. See [RC12 field HUD acceptance](docs/RC12_FIELD_HUD_QA.md).

---

# Traffic Police 1.6.0-rc.11 · First shift and driving instruments

Android Test candidate, code 69 on the RC10 Test package, based on verified RC10 `f412fd26312e2450f37fee157bf3a9c5b45334c4`. No change to main, save schema, release signing or Google Play. First-time players see the nearest work desk and its map marker. Arriving at a different base still allows their own choice. Police duty and entering a patrol vehicle are explicitly named; the dispatcher's next action is above folded crew commands. Driving opens a new five-shortcut layout with a low central cluster and a secondary switch panel, not a fullscreen menu.

Native Godot 4.8 (Dot): complete first-shift touch route, 144 driving layouts, 96 walking layouts, police/medical/fire dispatch and duty flows, four specialty scenarios, and general smoke passed. Real Android installation, physical phone readability, update-over-install, thermal behavior, and Play certification remain unverified. The local virtual display could not accept a connection; these checks are headless, not screenshots. See [RC11 QA](docs/RC11_FIRST_SHIFT_COCKPIT.md). APK publication and any CI result must be checked independently.

---

# Traffic Police 1.6.0-rc.10 · Contextual walking HUD

Android Test candidate, code 68, based on published RC9 `b273035ba69e38feab21808afe31031bd83af2ad`. Secondary settings are collapsed under «Настройки» while walking. Proximity-based vehicle and building controls and role radio stay separate. No production, package ID, signer or save schema change.

Godot 4.8 native checks passed for 96 walking layouts and 144 driving layouts, graphics settings, role radio and duty, and held service clicks. Android phone installation, thermal behavior and stability are still open. See [RC10 HUD acceptance](docs/RC10_CONTEXT_HUD_QA.md).

---

# Traffic Police 1.6.0-rc.9 · Game controls, dispatch and stopped traffic

Separate Android Test candidate, code 67. Based on RC8 source `03a0f2337b8c9667eed03e3b0d009a942ac5c15a` and signed RC8 publication `894c93e98dfe691ea1360ae42bd3ca8ddaaea9da`. Same Test package/key and min SDK 24, target API 36, strict static 16 KiB alignment checks. Previous releases and main remain intact.

[Rendered playtest and regression evidence](docs/RC9_PLAYTEST_QA.md) · [Radio action behavior](docs/RADIO_FLOW_QA.md). Physical phone installation, 16 KiB Android runtime, thermal testing and production release remain open.

---

# Traffic Police 1.6.0-rc.8 · Roadside fuel and Lantern Garden

Separate Android Test candidate, code 66, based on RC7 source `d4e8d2e9968052260221f45449795c887d397ded`. Signing continuity is pinned to verified RC6 Android Test publication `0ce5a8cb7674f98445463aacf1b0eeeb856ee3ee`; code 66 also exceeds the pinned RC7 source’s version. Preserves RC7 and main, Android 7+, the previous Test package/signing key, static API 36/16 KiB and player saves. Not a stable or Google Play release. Actual phone installation, thermal behavior and 16 KiB phone launch remain open.

[RC8 hands-on checks](docs/RC8_ROADSIDE_AND_GARDEN_QA.md). See the release evidence appended by CI only after it passes.

---

# Traffic Police 1.6.0-rc.7 · Quick duty controls and case handoff

Separate Android Test candidate, code 65, based on RC6 source abfc050fc3d96df3331136277220b377764a000e and immutable Android Test publication 0ce5a8cb7674f98445463aacf1b0eeeb856ee3ee. Preserves the Android 7+ package, same Test signing identity and strict target API 36 / native 16 KiB checks. Android 5/6 still use RC5. Main and prior candidates not modified.

[Duty controls](docs/SERVICE_DUTY_FLOW_QA.md) · [Radio and handoff](docs/RADIO_HANDOFF_QA.md) · [Fuel at zero](docs/FUEL_RECOVERY_QA.md) · [Social venues](docs/SOCIAL_HANGOUTS_QA.md). Phone installation, heat and a physical 16 KiB run remain unverified. No Google Play action.

---

# Traffic Police 1.6.0-rc.6 · Garage, specializations and manual graphics

Separate Android Test candidate, code 64, based on RC5 source 77150dbe7c8d4fe05d902147757e53a6e21b4d00 and immutable Test APK 44381d89def499deb17911f04e199b1a2a8b6119. Direct GitHub branch, no pull request or production operation. Keeps the Test package/certificate. The candidate moves to the API24+ Godot 4.8 line; **RC5 remains available for older Android 5/6**. Target API 36 and static 16 KiB gates are measured from the exact signed output; a real 16 KiB device and a phone thermal run have not been tested.

[Personal garage](docs/PERSONAL_GARAGE_QA.md) · [Police specialist work](docs/POLICE_SPECIALTIES_QA.md) · [Graphics and measured CPU passes](docs/GRAPHICS_POLICY_QA.md) · [Android compatibility and exact limits](docs/RC6_ANDROID_QA.md).

---

# Traffic Police 1.6.0-rc.5 · Emergency handovers and release preparation

Separate **Android Test candidate**, versionCode 63. Based on verified 1.6.0-rc.4 source `f022b3ff4d0bf14baf10c4e49e9472e494352cf0` (immutable Android Test publication `49633eee9972ba5fa542d922c8159fb80aaee824`), with the verified source-only CI checkout retained. Adds genuine second-patient collection, loading, transport and hospital handover; actual fire assistance progress; a live dispatch board, visible door transitions; and a bounded, naturally triggered two-car district incident. Same test package and public Test signer; not production and no Play account action.

[Emergency scenes](docs/RESERVE_SCENE_QA.md) · [District incident and acceptance](docs/DISTRICT_COLLISION_QA.md) · [Google Play evidence and open gates](docs/GOOGLE_PLAY_READINESS.md). Physical Android install, sustained play, frame pacing and heat and production AAB/signing/listing remain open. Clinical gameplay and autonomous EMS/fire/taxi loops are outside this candidate.

---

# Traffic Police 1.6.0-rc.4 · Full-game regression and city services

Separate **Android Test candidate**, versionCode 62, based on verified 1.6.0-rc.3 source `91d2f7ac467277bf600bbc1473407acf5e133cc3`. Main and all earlier candidates remain untouched. Scope includes three playable interiors, paid per-vehicle fuel, fictional arcade light marker and five targeted reliability fixes. The [whole-game coverage matrix and Android procedure](docs/FULL_GAME_AUDIT_QA.md) separate simulator evidence from outstanding physical checks.

Stable is not authorized; in-place installation, touch/audio on a phone and a 20–30 min thermal test are pending. See the Android CI evidence appended by the workflow upon success.

---

# Traffic Police 1.6.0-rc.3 · Siren and roof-flash hotfix

Separate Android Test candidate, code 61, based on verified 1.6.0-rc.2 source `4081d32971ee152cd0dab75ec2fac25303d79274`. Corrects missing/weak siren cues only: unoccluded rooftop lenses on Low/Ultra Low, audible player and routed spatial mixes, and service HUD availability at checkout. Prior branches and unrelated mechanics unchanged. [Audio, rendered-pixel evidence and phone steps](docs/SIREN_AV_QA.md). Physical Android follow-up pending.

---

# Traffic Police 1.6.0-rc.2 · District events and emergency priority

Separate Android Test branch, code 60, based on verified 1.6.0-rc.1 source `c9380e8034237f25a5758cf219d561c8105b2823`. Prior builds and main stay unchanged. Covers points 4, 5, 6, 6.1 and associated checks in 13. Includes district events, expanded road-routed reserves and role-colored, adjustable sirens with safety-first yielding. Additions for points 7–10 are deferred. [Full 15-point report and manual acceptance](docs/INCIDENTS_AND_RESPONSE_QA.md). Physical device acceptance remains open, not stable.

---

# Traffic Police 1.6.0-rc.1 · Streets, bays and dispatch

Separate **Android Test candidate**, code 59, based on verified 1.5.0-rc.2 source `43c966eb5a9bf5ef9daa4d514c25e0ddaa383d00`. Prior candidates and main are not modified. This package is limited to priorities 1–3: physical outdoor navigation, station/public parking and on-duty service radio with a mobile reserve. See [the 15-point engineering and playtest record](docs/STREETS_AND_RADIO_QA.md). Device installation, heat and frame pacing are not signed off; the game is not marked stable.

---

# Traffic Police 1.5.0-rc.2 · Park and plaza camera

Follow-up on isolated branch `traffic-police-v1.5.0-rc.2`, based on tested social-world source `2081b575f941f67f2eeeeb705b9ab1eee73bb509`. Android Test code 58, original package/signing identity. 1.5 RC1 and the 1.4 employment build remain unchanged.

The scene opt-in now permits the follow camera in the same bounded park and plaza corridors already open to pedestrians. In RC1 the park view could collapse to zero distance in pedestrian areas outside the road mask. A regression checks three park locations at four angles; actual social HUD render is re-captured. No photo merely substitutes for actual scene or bypasses acceptance. Physical Android acceptance still pending.

---

# Traffic Police 1.5.0-rc.1 · Social city

Separate Android Test branch `traffic-police-v1.5.0-rc.1` based on verified 1.4 source `194d87f66e14dcbe88cb16218fc87739e2002192`. Test signer and package unchanged, versionCode 57. Main and earlier branches untouched. **Not stable. Physical acceptance pending.**

Five distinct 6-slot plazas with visibly posed NPCs, time-varying routines, sheltered residents with non-criminal default and bounded local animation. Original 48 traffic units and 70 crossing walkers unchanged. Fair checks expose hidden state only after verification. Police can choose a justifiable disposition and use existing custody and rank systems. New area reports depend on current guests and a real simulated market hand-off; one optional active case with per-zone cooldown. Old traffic dispatch remains. Journal records persist; active social cases reset on restart.

CI adds native social tests, preserves 1.4 hiring/economy and earlier radio/taxi/traffic/HUD gates, renders seven real-game shots and verifies Android signing/manifest/payload. [Full ten-section audit and device acceptance](docs/SOCIAL_CITY_QA.md).

---

# Traffic Police 1.4.0-rc.1 · Employment, rank correction, infrastructure and purchases

Isolated branch `traffic-police-v1.4.0-rc.1` from verified 1.3 source `d4bc4064f2e8c07e349f4e1217e674498c7b73d6`. Old releases and main remain untouched. Same Android Test public signer/package, higher code 56. Physical gate remains open.

Fresh start without employment. Work is a status screen; all hiring/resignation happen at world kiosks within reach. During a shift or checked-out service vehicle, transfer is blocked with a reason. The common Moonlight garage sells and parks a real personal vehicle; active professions have working upgrades. Existing police garage retained. Completed emergency calls earn their own in-game wallet receipts rather than taxi pay. Old valid work migrates as employment and progress; legacy overlap cannot re-credit a taxi ride.

Automatic police promotions repair XP/rank disagreement on completion or load. A prior awarded rank cannot drop. Salary and rank-dependent quality bonuses are locked when each shift begins; already paid shifts are not repeated. 48 traffic units and 70 pedestrians unchanged. Main world, touch and HUD gates are retained. Exact release evidence appended by CI. [Full acceptance and file inventory](docs/EMPLOYMENT_QA.md).

---

# Traffic Police 1.3.0-rc.1 · Four independent selectable professions

Separate test branch `traffic-police-v1.3.0-rc.1`, from the verified 1.2.0-rc.1 source `0ef396c4bf6d8496543850efcdeb63c3f47f4e8e`. Main and earlier candidate branches stay untouched. Android Test package unchanged; versionCode 55. Official release and physical device acceptance are open.

- Native 2 × 2 role selection on first launch, or on foot through «Профессии» when safe. Police, Taxi, EMS and Fire can each start directly at their own base with their own clothing, vehicle and repeatable assignments. Police activity does not run concurrently with civilian work. No forced introductory police shift or civilian work attached to the police career.
- Saved police history, level, elapsed duty, and available garage keep their separate context. Active compatible civilian work resumes in its own role; legacy duty overlap safely rejects old pending taxi state without losing completed fares. Prevent switching while driving, transporting or with a pending police case.
- Original pedestrian/player rig and vehicle collision bounds are preserved. All four role outfits and vehicles have differentiated silhouette, badges and reflective trim; new roster layouts support the existing Android safe areas. No extra light sources or traffic instances.
- Android CI has first-run four-role selection/restart checks, live dispatch and old-save regression, original police/traffic/HUD suites, actual selector and four model renders, unchanged signer/manifest/CRC and compiled payload validation. [Test protocol](docs/PROFESSIONS_QA.md). No physical tests implied by green CI.

---

# Traffic Police 1.2.0-rc.1 — Unlimited taxi, hospital and fire response

Separate Android Test candidate on `traffic-police-v1.2.0-rc.1`, based on verified 1.1.0-rc.1 source `03c5aecf463d08b03e9d75b3f1809093423cff8e`. Main, RC2 and the previous taxi branch remain unchanged. Same test package/signature, higher Android versionCode 54. Physical acceptance still open; **not stable**.

- No new or resumed taxi, medical or fire task while a police shift is still open. Only one vehicle/work role can be active. Once off duty, each job is repeatable; taxi offers continue until manual return. No pay for waiting, abandoning a fare, duplicate clicks or rescue calls; police economy remains separate.
- One usable hospital and one fire depot on the east side of the station road. Dedicated vehicles, roadside arrival mechanics, patient delivery, a timed fictional smoke call and return-to-base. Buildings, map markers and static emissive art; no external assets, dynamic lamps or additional roaming traffic.
- Profile preserves police progress, taxi balances/receipts, counters and compatible active civilian stage. An RC1 active taxi phase that overlaps police duty is closed without a new payout. A blocked respawn waits for a free curb; normal work returns can use the existing routing/recovery aids.
- Native gates cover original UI and city systems, a 13-fare sequence, all 20 directed charging pairs, viewport touches, strict shift/callback guards, local checkpoint migration, duplicate payout protection and live-traffic trips for all three jobs. Real screenshots are collected in CI, and the Actions publication records the verified commit and signer. [Details and Android acceptance](docs/PUBLIC_SERVICES_QA.md).

---

# Traffic Police 1.1.0-rc.1 — Evening taxi / «Янтарный пассаж»

Separate Android Test expansion `traffic-police-v1.1.0-rc.1` from verified RC2 source `27a08169416de266be42dd83c730aec27093c890`. `main` and 1.0.0-rc.2 remain unchanged. Package az.demo.trafficpolice.test, test signer unchanged, versionCode 53. This is NOT a stable or production release. The RC2 physical-device gate is not waived.

Playable loop: walk across the road from the station to the checkerboard depot at (-8.4,-23), take an evening taxi after the shift or during a voluntary unpaid break without an active case, collect at the marked curb while stopped and deliver to earn the stated fare. Three rides lead back to the depot, where the player hands back the taxi and resumes the prior police duty status. Return early before collecting a passenger. There is no taxi XP, automatic salary, bonus for abandoning a fare or offline income. Five rotating journeys; completed fares and the current stage survive restart, which puts the vehicle back at the depot safely rather than into moving traffic. Off-duty taxi does not issue police orders. Existing police profile, grade and garage remain intact.

Three new original procedural facades, existing-traffic district, a clock synchronized to game time, night cinema marquee, market awnings, a waiting passenger and real yellow cab. No additional dynamic street lights, external art, plugins or network calls. Visual checkpoints: 39_amber_district.png and 40_taxi_duty.png. No second-driver business, hospital or fire station gameplay is included in this first expansion.

Automated validation: headless original-screen touch and navigation, RC2 profile without taxi data, role separation, wallet payment, mid-order reload, depart/return and replay; full existing native smoke, render, identity and packaging gates in Android CI. Cloud Godot 4.8 additionally passed all three actual journeys and the return to depot with 48 traffic vehicles, the 144-layout HUD check and the original RC2 radio-touch regression. A passing workflow appends its exact publication evidence below. On-device update, frame pacing, readability and long play still need physical Android acceptance. [Play and acceptance steps](docs/EVENING_TAXI_QA.md).

---

# Traffic Police 1.0.0-rc.2 — Android Test stabilization candidate

Branch `traffic-police-v1.0.0-rc.2`; package `az.demo.trafficpolice.test`, versionCode 52, existing test signer, no save-format changes. Includes the RC1 radio fixes and version preflight, and a fix for cars clipping the central regulator circle. Physical Android update/long-run acceptance is still required before a stable tag.

With the old left-turn controls, the vehicle footprint intersected the 1.28 m circle on 120 of 392 intersection connectors. Only while regulating, the occupied junction bends left turns earlier. Unattended junctions retain the original route geometry and timing. Do not enter manual mode in the middle of a reserved vehicle movement; on exit keep that car’s protected curve until it clears the junction. Lane IDs, endpoints and signal ownership are preserved. Continuous segment tests now find zero intersections across all 12,544 baked segments; minimum clearance from the officer's centre to the body is 2.15 m. In a live simulated congestion call 8 vehicles crossed under the officer's signals; automatic operation resumed afterward. Native cloud regression used Godot 4.8. The CI version remains 4.4.1, and official Android release is not authorized by this test build.

[Device acceptance procedure](docs/RC1_ACCEPTANCE.md) applies to RC2 as well.

---

# Traffic Police 1.0.0-rc.1 (Android Test; not stable)

Isolated stabilization branch: `traffic-police-v1.0.0-rc.1`, based on the 0.29 working tree at commit `3544c417678f7ceb230897ae54ba244e9d8fbb8a`. Earlier checkpoints below remain historical. App/update identity: `az.demo.trafficpolice.test`, versionCode 51; no save migration or public test signer change.

The 0.29 attempt reused code 50 and failed Actions run 50257154159 with “Version code must increase”. The workflow now derives the version and filename from the two export presets/project metadata and rejects a reused channel code before SDK setup. Publication is restricted to the intended branch and refuses a moved head.

A real radio menu on a short screen used to accept invisible commands and swallow drag events. The input fix clips hit-testing, gives the active finger explicit scroll ownership and suppresses command activation after a drag or cancelled press. The new `radio_touch_smoke.gd` uses real screen-touch events through the root viewport, selects the second crew, scrolls to a previously clipped action, dispatches it and observes crew movement. Baseline failed; patched cloud Godot 4.8 headless passed. GitHub Actions on pinned Godot 4.4.1 remains the Android Test build authority.

**Device gate (open):** install over the previous Android Test build without uninstalling; verify existing profile, pedals and radio on the actual phone, check dusk/night, play 20–30 min in dense traffic, then background/resume. Do not mark v1.0 stable or use production signing until those checks are recorded. See docs/RC1_ACCEPTANCE.md.

---

# Traffic Police v0.28.0: combined v0.27 and v0.28 development checkpoint

Active branch `traffic-police-v0.28.0`, based on the published v0.26.0 commit `08de32b91694506aa4d2f505ff85fe764fbb6b47`. VersionCode 50, the Android Test package and signing scheme retained. GitHub `main` remains on an older project version and is intentionally not overwritten.

Implemented in the source: three pursuit behavior profiles (ordinary, aggressive, wanted/stolen) with progressively greater resistance to surrender and small speed differences, while retaining the siren-optional close-range capture and existing backup. Introduced a rate-limited autonomous patrol investigation (one active autonomous task, no new vehicle or NPC objects, one scan per 55 seconds), using only observed wanted/stolen, red-light or 82+ km/h speeding evidence. The existing police crew drives to the incident, records an automatic on-scene result, returns to its original route and releases the vehicle. Lieutenant and above can enable/disable the issuing of new autonomous tasks from the radio; counts and crew status appear there. Real-world monetary fines are not generated.

Existing city collision, custody, pedestrian, priority and five-minute traffic tests retained. Native `AUTONOMOUS_PURSUIT_028_SMOKE_OK` and Android version/signature/CRC/ZIP tests are release gates. Advanced coordinated roadblocks, physical arrest animations, detailed police records and real-phone 20–30 minute stability testing remain pending. Do not claim release success before CI passes and exact APK/ZIP are published and verified.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50240892727 from 1174db0dc773ca1d439fc3f13481482ff9808b91. Artifacts: builds/v0.28.0. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50469017863 from 5715bffbb3567563a13c53ca42c0977120eff0f2. Artifacts: builds/v1.6.0-rc.9. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50552527660 from ee61737912525305ddc80b65559855c3d467a95c. Artifacts: builds/v1.6.0-rc.10. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50658469213 from 54617482e8fbac420aae6be5018cf3e88d94796e. Artifacts: builds/v1.6.0-rc.12. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50662164567 from 9dd047f5def0e1c0234a9df6916a5071f2abcaaf. Artifacts: builds/v1.7.0-rc.1. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50664471571 from 7cdf3d00f539b8d9806618c4b7e4428a64d7e2be. Artifacts: builds/v1.7.0-rc.2. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50667829142 from 632dbacbb59c34622a6e632466e00bae60960e11. Artifacts: builds/v1.7.0-rc.3. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50671671076 from 5ec8af55c0075337c5e81b6fcb7ef0f5bcce830c. Artifacts: builds/v1.7.0-rc.4. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50680955727 from b42d0400e9d52ddca13c8f39491ffede745028eb. Artifacts: builds/v1.7.0-rc.6. Physical Android acceptance remains open.

## Android CI build
Godot 4.8 test gates, signed APK and byte-identical ZIP passed in Actions run 50742726580 from 2710e37fa756b5f23f201fc18c708d9196e84060. Artifacts: builds/v1.7.0-rc.8. Physical Android acceptance remains open.
