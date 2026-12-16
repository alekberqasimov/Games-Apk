# v0.24 — Functional Access & Gameplay Audit
Status: proposed implementation specification, source audit of v0.23.5; no gameplay patch in this commit.
Source: scripts/patrol.gd on v0.23.5, inspected after APK publication. Device reproduction pending.

## Confirmed code defects and limitations
| ID | Source lines (v0.23.5) | Finding | Priority |
|---|---|---|---|
| FA-01 | 8091–8128 | Crew orders require on-foot mode, no open cases and a nearby junction; UI depends on baton visibility. Command authority is incorrectly coupled to physical traffic control. | P0 |
| FA-02 | 4447–4448, 4518–4519 | Dispatch availability requires no open cases; no independent queue for incoming offers during work. | P0 |
| FA-03 | 4699–4702, 1740–1751 | Any active dispatch, including an offer, hides target/stop/document controls and blocks new stops. | P0 |
| FA-04 | 2365–2396, 2455 | Stop and radar visibility varies with driving speed and other HUD state; radar inherits target visibility. Walking stop is not explicitly prohibited by request_stop; reported disappearance requires device reproduction. | P0 |
| FA-05 | 2410, 2376, 4702 | Career/history inaccessible in car or active incident; read-only access should be independent of field actions. | P1 |
| FA-06 | 8020–8034, 8126–8128 | Escort start requires walking, idle state, distance from station and baton visibility; recall disappears in vehicle. | P1 |
| FA-07 | 4547–4558 | Specialization only weights dispatch scenarios; no direct specialty prohibition found here. Reported inability to accept/stop likely shared state gating, not proven specialty restriction. | P0 |
| FA-08 | 8134–8143 | Baton mode hides all other controls including career/history; no radio access. | P1 |
| FA-09 | 1883–1905 | Document inspection correctly requires stopped target and close on-foot proximity; distinguish physical inspection from remote plate/database query. | P1 |
| FA-10 | 8097–8108 | District assignment lacks explicit unit state/reservation checks beyond transport/turning/lane change. Could conflict with other jobs. | P0 |

## Target architecture
Single action policy evaluates action ID, rank authority, duty status, actor context, target validity, physical safety, resource reservation, mission state and UI state. Return allowed, reason code, user-facing explanation, permitted alternatives. UI and execution use same decision; no duplicated independent guards. Specialization influences mission weights, equipment and optional training, never baseline police authority. Rank grants cumulative authority; no demotion or save migration loss. Physical constraints remain: no tablet editing at speed, no personal inspection from moving vehicle, no baton while driving, no unsafe simultaneous physical tasks. Voice/radio quick actions usable while driving. Read-only career and history available on foot or stationary in vehicle; defer full screen while moving.

## Action matrix (all ranks unless specified)
| Action | Walking | Driving | Station | Busy |
|---|---|---|---|---|
| Select/scan vehicle, plate query | nearby valid target | quick scan with safe speed | database only | read-only permitted |
| Signal stop | nearby valid target | safe speed and valid target | no | block only if conflicting physical case; delegate if eligible |
| Physical documents/fine | stopped target within 6.5m | park and exit | case records only | current case only |
| Receive/preview dispatch | yes | radio | yes | yes |
| Accept personally | if capacity | radio | yes | queue or explicit switch, no silent abandonment |
| Decline/defer | yes | radio | yes | yes |
| Request assistance | yes | radio | yes | yes |
| Assign call to free unit | lieutenant+ | radio | yes | yes, independent of personal case |
| Assign district | lieutenant+ | radio | yes | yes |
| Escort command | captain+ | radio | yes | subject to unit availability |
| Recall/reassign own unit | authorized | radio | yes | yes |
| Baton | safe junction on foot | park and exit | no | one physical task |
| Career/history | yes | stationary/read-only | yes | read-only |
| Start/settle shift | safe idle | parked | yes | settle only after cases resolved |

## Dispatch lifecycle
Separate offer inbox from active personal case. IDs stable. States offered, deferred, accepted_personal, assigned, enroute, on_scene, resolved, declined, expired, cancelled, failed. At most one active physical personal case; bounded inbox (proposed 3), bounded concurrent assigned units (actual free unit count). Offers never disable routine controls. Busy player can defer, decline, request backup, or assign if authorized. Assigning creates reservation atomically, records owner, target, ETA, reason, status. No instant fake completion; AI reaches valid scene using existing route/safety checks. If no free unit, show reason and retain offer. Timeout or failure returns eligible call to queue, releases reservation. No duplicate rewards; player earns command quality credit only after verified outcome, not personal fine or full personal case payout. No teleporting or deleting traffic. Restore/reconcile on save/load; no stranded reservations. Prioritize emergency, then age; do not spawn incidents on reserved vehicles.

## Rank and specialty
Keep 15 existing ranks and IDs. Ranks 0–6 baseline patrol, radio support and own calls. Rank 7+ (lieutenant) dispatch/district assignment; rank 9+ (captain) escort and multi-unit coordination subject to availability. Higher ranks retain all lower permissions. General patrol, traffic inspector, response, interception all receive every baseline call; weights favor respective duties, fallback to valid scenario. Motorcycle is vehicle type, not authority; personal prisoner transport requires suitable car or support. Changing specialty affects next shift, not active case or salary. Any future training gates apply only to genuinely specialized actions, not routine stops or dispatch.

## UI
Persistent compact radio button with unread count, quick accept/defer/assign/backup; separate target, stop, radar, plate and physical documents. Show unavailable action with precise reason when useful, rather than silently hiding. Example: «Выйдите из машины для проверки документов», «Нет свободного экипажа», «Требуется звание лейтенанта». No dependence on baton visibility. While moving, compact radio only; parked full panel. Keep pedals, arrows, wheel, joystick, safe-area and 30 FPS low default. Distinct active case and incoming call indicators. No overlapping controls at 1280x720, 1664x720, 1920x720 and phone aspect ratios.

## Implementation batches
24-A: policy/action inventory, reason codes, regression tests, remove unrelated visibility coupling.
24-B: independent dispatch inbox, defer/accept/assign, unit reservation and lifecycle.
24-C: radio UI, district selector independent of local junction, recall, escort controls, read-only career/history.
24-D: specialty matrix, physical vs remote checks, save migration, rewards, conflict arbitration.
24-E: full regression and signed APK; publish only after CI success and report device acceptance separately.

## Acceptance tests
1. All 15 ranks x 4 specialties: baseline select, stop, scan, dispatch preview/accept when idle; no authority lost after promotion or specialty switch.
2. Walking away from car: select nearby valid vehicle, stop, approach, inspect; remote plate query distinct.
3. Moving car: radio accept/defer/assign, no full tablet distraction; parked car: full radio/history.
4. Offered call does not block stop; active stop receives offer; defer or delegate without abandoning case.
5. Lieutenant at arbitrary road position and inside station assigns free crew to selected incident/district; junior sees rank explanation and can request assistance.
6. No free crew, occupied crew, transport, escort, cancellation, unreachable route, timeout and save/reload: no double booking or reward.
7. Captain recalls escort while driving or on foot; unit resumes prior valid route.
8. Baton active: radio accessible; physical stop requires finish baton first; signal restoration preserved.
9. End shift: no new personal case after cutoff, existing case can finish, assigned jobs reconciled, salary paid once.
10. Legacy saves preserve rank, balance, vehicles, medals, specialty and signer; existing pursuit/custody/traffic/navigation tests remain green.
11. Android physical device: test all controls and mission transitions, 30 FPS low, no freezes; CI alone does not establish device usability.

## Release gate
No claim of fixed gameplay until code implementation and tests. No APK link until published binary verified. Keep v0.23.5 working baseline and use separate v0.24 branch.
