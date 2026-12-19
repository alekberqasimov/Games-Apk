## Android Test 1.6.0-rc.9: смена у своей базы, рация и движение

«Завершить смену» находится у своего участка, больницы или депо. Для выхода из остановившейся машины не нужно ехать на базу. Порядок запроса, принятия и передачи действующего вызова проверен отдельно для служб. [Как повторить проверки](docs/RC9_PLAYTEST_QA.md).

## Android Test 1.6.0-rc.8: подвоз топлива и новый восточный парк

- Если машина остановилась с пустым баком, отдельная кнопка вызывает платную дорожную службу. Деньги списываются только при заправке; аварийный запас в «Настройках» остаётся запасным вариантом.
- В восточном деловом районе открыт второй парк с пешеходным входом и местными группами. Статус смен и доступность профессий не меняются.
- [Порядок проверки на телефоне](docs/RC8_ROADSIDE_AND_GARDEN_QA.md).

## Android Test 1.6.0-rc.7: выход из машины, быстрая смена и передача вызова

На остановившейся служебной машине «Выйти» больше не требует парковки. «Закрыть смену» можно на месте, а увольнение остаётся отдельным подтверждаемым действием. Рация объясняет ограничения и позволяет передать уже принятый дорожный/медицинский/пожарный вызов реальному экипажу. При нулевом баке доступны АЗС и ограниченный резерв в настройках. [Ручная приёмка](docs/RADIO_HANDOFF_QA.md).

## Android Test 1.6.0-rc.6: личный гараж, профильная работа и графика

В «Маяке» можно владеть несколькими машинами: купить, выбрать, доставить на свободное место, доработать или продать. У каждой машины свои топливо, детали и парковка. В полиции специальности дают отдельные выезды и премию за подтверждённые результаты. Ручная графика больше не падает в Ultra Low: адаптацию можно включить отдельно. Это кандидат для Android 7.0+; владельцам Android 5/6 оставлена предыдущая RC5. [Проверки и ограничения](docs/RC6_ANDROID_QA.md).

## Android Test 1.6.0-rc.5: передача пациента, работа резервов и живая диспетчерская

Вторая скорая теперь забирает и доставляет того же пациента до приёмной. Пожарный резерв видимо работает на основном или втором очаге. В участке появилось живое табло, у служебных помещений — короткий переход. Редкое ДТП на карте можно принять по рации и отработать с теми же двумя автомобилями. [Сценарии приёмки](docs/SERVICE_FINISHING_QA.md). Это не выпуск в Google Play.

## Android Test 1.6.0-rc.4: аудит, помещения и топливо

У участка, больницы и пожарного депо есть входы в рабочие помещения. На трёх АЗС можно заправиться с игрового кошелька; запас сохраняется отдельно для машин. У участка доступен условный световой маркер для полицейского на смене: он не наносит урон и не заменяет проверку и оформление. [Проверенные сценарии и приёмка на телефоне](docs/FULL_GAME_AUDIT_QA.md).

## Android Test 1.5.0-rc.2: люди, проверки и живые вызовы

Android Test 1.6.0-rc.2: [district events, routed assistance and siren/yield acceptance](docs/INCIDENTS_AND_RESPONSE_QA.md). New interior, fuel, equipment and spending work remains staged separately.

Android Test 1.6.0-rc.1: see [street, parking and radio QA](docs/STREETS_AND_RADIO_QA.md). This candidate covers priorities 1–3 only; broader city and service expansion is still tracked separately.

В парке, у остановки, на рынке, в аллее и во дворе появились гуляющие, сидящие, ожидающие, разговаривающие и спящие люди. Полицейский может проверять любого возле тротуара, не узнавая скрытых сведений до запроса в планшете. Диспетчер теперь предлагает шесть видов выезда из текущего состояния этих зон, а результаты проверок попадают в **«Журнал» → «Люди»**. Дорожные вызовы, трудоустройство, заказы/покупки и прогресс предыдущей версии остаются. Камера сохраняет обзор в открытых карманах парка и площадок.

[Полное описание, файлы и ручная приёмка](docs/SOCIAL_CITY_QA.md).

## Android Test 1.4.0-rc.1: найм в городе, звания и покупки

Новая игра начинается без работы. Идите к стойке участка, таксопарка «Янтарь», больницы или депо № 2 и нажмите **«Устроиться на работу»**. **«Работа»** показывает статус, но не нанимает. Чтобы сменить работодателя, закройте выезд или смену, сдайте служебную машину, увольтесь у своей стойки и идите к другой.

Полиция повышает звание автоматически по XP и репутации. Новый оклад и коэффициент премии действуют со следующей смены. В «Маяке» напротив больницы можно купить личный хэтчбек; у баз работают покупки улучшений. [Все изменения, ручная проверка и ограничения](docs/EMPLOYMENT_QA.md).

## Android Test 1.0.0-rc.2

The radio supports finger scrolling and rejects taps on clipped controls. At a congestion call stand inside the blue ring and direct traffic as before: corrected left turns keep the full vehicle footprint out of the ring. Test candidate, not a production release; [verify in-place update and a 20–30 minute real shift](docs/RC1_ACCEPTANCE.md).

## Android Test 1.0.0-rc.1

Release candidate, not device-certified. On a short landscape screen swipe the radio list to reach lower commands, tap the crew selector to cycle units, then “Экипаж к моей позиции”. Swiping or releasing outside a row does not dispatch a command. See [RC1 acceptance](docs/RC1_ACCEPTANCE.md) for update checks. Production and public test builds are separate applications.

# Traffic Police Simulator 0.24.3 source candidate
Targeted traffic CPU/allocation optimizations; native validation and Android APK generation are pending. The previous verified build is v0.24.2. See STATUS.md for checkpoint and acceptance gates.

# Traffic Police Simulator 0.22.0 candidate · 22-A
The owner reported stutters/freezes while driving v0.21.0. This candidate uses an Android conservative session start (Low / 30 FPS target), opt-in rear-view rendering in driving settings, and an allocation-light route search; existing graphics preference, city, 48 vehicles, 34 pedestrians, all controls and police functions are retained. Manual quality selection remains available. Android Test code 40; same package and public test signing identity. Physical device acceptance is required before the city expands. See [driving stability QA](docs/DRIVING_STABILITY_022_QA.md) and STATUS.md.

## Previous candidate
# Traffic Police Simulator 0.21.0 candidate
This Android stability update preserves the v0.20.0 driving console, all steering modes, traffic, pursuits, careers and custody. Android Test code 39, same package and test signing fixture. Settings show «Авто» before the effective graphics profile when sustained load reduces visual quality; selecting another graphics profile resets that session limit. Traffic and score never change with the fallback. See [stability QA](docs/STABILITY_021_QA.md) and STATUS.md for build and physical device acceptance.

## Earlier builds
# Traffic Police Simulator — Godot 4.4.1

## v0.19.0 · Traffic Police Test

Autopilot now explains a stop and shows a countdown while waiting for the next green light. Two walkers can cross together on separate parts of the zebra. Traffic must wait until both reach the sidewalk. The signal poles, housings, sockets and crosswalk markings share static geometry per intersection. See [traffic tests](docs/CITY_FLOW_QA.md).

After checking a wanted citizen or completing the driver checks, choose «Задержать лично» or «Подкрепление · 5 с». For a personal delivery, escort the person to your stopped car and use «Посадить в авто». Drive manually or align with the lane at 9 km/h or slower and tap «Авто до участка». Get out near the blue marker and choose «Передать в участок». A correct delivery adds up to five reputation points. See [acceptance checks](docs/CUSTODY_QA.md).

Confirm the backup handoff after five seconds and continue the shift. Look for a yellow ring on the map and open «Журнал» → «Задержания» to follow the assigned unit. Two patrols can work at once. A third case waits for the next free car. Doors animate on entry, exit, boarding and intake.

Android Test uses package `az.demo.trafficpolice.test` and version code 36. Use the same test channel to retain the existing profile.

## Previous versions

v0.13.1 Performance candidate. Previous v0.11.0 verified artifact: https://github.com/alekberqasimov/Games-Apk/actions/runs/49281133352 . All prior patrol, garage, 15 career stages, climate, steering and siren autopilot priority retained; dispatch completion remains five seconds.

Explore 25 connected intersections, 96 directed lanes and four outer districts. The two perimeter avenues have two physical lanes in each direction. The original city center and station remain in place. The map and district name reflect the wider world. Outer architecture uses lighter details; traffic is capped at 48 civilian vehicles and 34 pedestrians. Ordinary AI selects lanes at junctions, no unrestricted mid-block lane changes yet. Android device acceptance and CI pending.


Owner-requested road visibility fix preserves dark matte asphalt and independent, wider road paint in Low/Medium/High. Civilian lane changes on paired avenues use conservative clearance, gradual motion, exact-stop support and shared occupancy. Rush-hour flow and adaptive gaps vary with game time; same vehicle population. CI and phone acceptance pending.


Owner-requested stability pass: exact traffic indexing, repeated mesh batching, distant detail limits, shorter shadow ranges, Android 3D resolution scaling, reduced sky regeneration, cached responder routing and less frequent HUD refresh. Same world population and enforcement. FPS limits 30/45/60, actual device performance pending.


## v0.13.2 candidate — Field operations
Owner confirmed v0.13.1 stability. Reverse-only overlap recovery, manual and automatic beacon priority, cross-traffic yielding and field tablet with detected/all/selected filters and evidence-only batch selection. Phone acceptance pending; no automatic citation without officer action.


## v0.13.3 candidate — local lane recovery and case workspace
Manual “На полосу” action at near-zero speed searches the nearby directed road lanes for a collision-free pose with clearance. No traffic relocation or progress reset. The tablet now has six larger charge cards per page, explicit evidence filters, and a persistent case summary with selection controls. CI and owner acceptance pending.


### Android installation and updates
Default builds are **test-only** with a fixed public test signing fixture and isolated package `az.demo.trafficpolice.test`. Install once alongside the old app; future test updates preserve that test app's data if certificate and version checks pass. Download the verified APK and ZIP from the intended versioned build directory when both are published. Older versions may only have an APK. Official releases require secure owner-managed signing and a different package. See [Android signing](docs/ANDROID_SIGNING.md). Never install third-party APKs signed with the public fixture.


## v0.14.0 candidate — Police operations
The nearby target button cycles eligible cars in distance order. A dedicated radar button cycles nearby cars with an already observed speeding or red-light event; hidden inspection/database data are not revealed and no fines are issued automatically. Protocol journal provides selectable recent records, pagination, confirmed charge details, decision quality, and captured shift, district and radar evidence. Older stored protocol records remain readable. CI and phone upgrade acceptance pending.


## v0.15.0 candidate — Living City, emergency services
Five dispatcher scenarios, randomized offers, three priority levels, emergency arrival time limit and physical ambulance/fire units (bounded to one active responder). Medical kit and stylized engine smoke distinguish scenes. Emergency vehicles request same-direction yielding and intersection priority without disabling normal collision, pedestrian or signal safeguards. Reports still resolve in five seconds; visible service units depart afterward. Five report options fit a two-column layout. Additional multi-vehicle accidents, ambient patrols, roadworks and pedestrian variation remain next batches. CI and physical acceptance pending.


## v0.15.1 candidate — multi-car calls and roadwork scenes
Two additional dispatch cases: a two-car incident using existing same-lane traffic positions and a temporary roadwork obstruction represented by a stopped vehicle and visible signage. The multi-car scene is offered only when two eligible vehicles are already spaced 9–17m apart. Both participants block their lane, stay in place until resolution, and are cleared or released together. Seven report options, five-second completion, independent reward accounting and participant journal fields. This is a simulated dispatch incident, not a physical crash simulation. CI pending.


## v0.15.2 candidate — autonomous city patrols
Two of the existing 48 traffic slots are dedicated police units with their own cyclic routes, ordinary signal rules, unique plates and blue minimap markers. They are not selectable for civilian enforcement and do not share the dispatched responder route. Three driver styles vary following gaps and acceleration within existing safe bounds. Civilian traffic chooses an available legal outgoing road to avoid active incidents; the existing lane-change, collision, pedestrian and junction guards remain active. Ambient units are intentionally not autonomous fine issuers. CI and device acceptance pending.


## v0.16.0 candidate — Career & Economy
Three rotating shift assignments reward correct decisions and completed calls with bounded optional bonuses. Existing salary, 15 ranks and fines separation preserved. Personal finances now include a rolling transaction journal of shift payments and purchased vehicle upgrades. Legacy saves retain balance, rank, and current shift pay terms; older wallet transactions are not fabricated. CI and actual phone upgrade acceptance pending.


## v0.16.3 combined career expansion candidate
Six permanent service medals with one-time premiums paid on shift settlement; service counters start with this update and do not invent historical achievements. Four specialization paths, selected between shifts subject to rank and reputation, with fixed next-shift allowances and quality-based tasks. Six fleet variants reuse existing three body geometries, with new liveries/specifications; four wallet-funded upgrades including tires and steering response. All money is fictional. Requires prior regression checks and CAREER_EXPANSION_SMOKE_OK; phone acceptance pending.


## v0.17.0 Realistic Experience candidate
Player-only animated wheel rigs and visual chassis lean, bounded manual cornering and acceleration, brake/reverse lighting, original procedural audio, quality-gated night beacon and speed-sensitive camera/rain. NPC geometry batching and collision guards preserved. CI and device acceptance pending.


## v0.18.0 Citizen Interaction & Career candidate
Voluntary sidewalk contact with fictional identity records, separate document/wanted queries, evidence-gated dispositions, persistent citizen contact history, bounded role exchange at shift boundaries, next-shift specialty queue, four uniform presets and fictional rank insignia. No physical detention transport or real-world police data. Native/Android CI and phone acceptance pending.


## v0.18.1 Stability & Scenario Depth candidate
Restored urban-speed steering with corner-aware gas, validated tree footprints, citywide shared street-light geometry and bounded active light pool, seven distinct field procedures and evidence-gated response decisions, scenario rotation influenced by specialty. Existing city size, save format, signer and five-second service preserved. Native/Android gates and physical phone acceptance pending; no expansion until stability confirmed.


## v0.18.2 Arrears & Backup candidate
Shared persistent arrears across citizen/driver roles; separate collection receipts, journal, no duplicate payment; 10-second scripted on-foot support with explicit handoff; 20-second pursuit radio support, responder physically follows traffic. No detention for debt alone. Native and phone acceptance pending.


## v0.18.3 Fast Patrol & Reputation candidate
Five-second ordinary support/service waits, immediate close-range capture without siren, severity-weighted reputation with persistent per-shift duplicate protection. Deadlines and anti-repeat cooldowns unchanged. Physical prisoner transport is not yet implemented.

Dispatch: one scene-specific confirmation, no unrelated incident choices. ДТП shows only the actual number of vehicles.


## v0.18.4 Arrest & Transport
Choose personal detention or existing backup after evidence. Restrain, escort, load near a stopped patrol car, drive to station and process for five seconds. Pending custody and the new journal survive reload; the scene is reconstructed safely at the officer after restart. This version introduced a representative actor and a cuff indicator.
