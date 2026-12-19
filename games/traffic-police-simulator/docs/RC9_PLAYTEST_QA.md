# RC9: player-path findings and regression checks

Tested with real rendered Godot 4.8 desktop gameplay (OpenGL), regular keyboard/mouse input through the window and disposable profiles. Separately, the native fixtures drive the same game scene, touch handlers, economy, and traffic state under known conditions. Neither proves actual Android touch, install, heat or FPS.

| Impact | Observed in RC8 | Correction / check |
| --- | --- | --- |
| High: stopped vehicle can block traffic | A real stop request during a turn froze the target in a connector; 29 simulated seconds later the same car still owned the junction and had moved 0 m, with no accepted dispatch. An abandoned roadside stop and an ownerless stationary state also held normal traffic. | Do not freeze cars mid-connector or lane change. Release abandoned or ownerless stationary state using normal movement while protecting an active inspection, case, official scene, custody and reserve ownership. Four live-city fixtures check connector progress, same identity, follower motion and protected dispatch. No blanket despawn or teleport. |
| High: dispatcher does not behave consistently | Request and acceptance were combined under one label; the first request closed the panel. Closing radio did not immediately bring back the world controls. A stale action could accept an offered police call after duty ended. | Distinguish request, live offer and accept; keep the offer readable in the panel; restore world controls on closure; reject stale off-duty acceptance. Three role touch paths plus the legacy physical crew return tests. |
| Medium: shift controls appear far away or go invisible at base | Walked well away from the police desk on an accepted report and still saw «Завершить смену». Exiting the cab straight from Settings left an apparently missing button even at base. | Only at the active role’s own base (8 m, or matching accessible interior); no precise bay, parking handback or crew waiting. Park safely to end from the cab. Foot visibility survives modal/cab transitions. Remote, wrong-base and moving callbacks cannot settle money or close active work. Separate stopped field exit remains independent; resignation remains separate. Taxi behavior unchanged. |
| Medium: doorway view hides the room | At the regular police entrance after the door transition, the third-person view was squeezed into the avatar's back. | Use an eye-height view only while the indoor wall leaves no third-person clearance, then restore the player's chosen third-person view. Verified with a real doorway and the room-entry/exit regressions. |

## Native regression evidence

- `service_duty_flow_smoke.gd` for police, medical and fire: actual compact touch, signed-off near/far and wrong-base checks, checked-out cab, safe exit from Settings, live assignment cleanup and exact retained payments after reload.
- `radio_flow_smoke.gd` for police, medical and fire plus legacy real crew motion/return and keyboard-driving/radio tests. Already accepted work remains valid and is not resubmitted.
- `traffic_orphan_smoke.gd` modes `connector`, `ownerless`, `abandoned`, `protected`: 48 vehicles / 70 crossing pedestrians, no IDs replaced, no surprise payout, real advance and unaffected genuine queued cases. Police stop during a connector: 0 m in the RC8 reproduction, approximately 166 m actual advance after the fix in the deterministic scene; other recoveries moved over 50 m.
- `service_interiors_smoke.gd`, 144 dashboard layouts, existing roads/taxi, roadside fuel, park, profession and save gates stay in CI.

## Phone check after installation

From an active shift, stop away from base: **Выйти** remains usable and **Завершить смену** should not be present. Stop near your own station, hospital or depot, outside the painted bay; end the shift without waiting for other crews and without resigning. Open **Рация**, request and accept the matching dispatch, then check the command status or why it is unavailable. A red signal, pedestrian or genuinely active incident may still hold traffic appropriately. If a persistent abnormal queue recurs, note its junction and whether a stop/call had just been triggered.
