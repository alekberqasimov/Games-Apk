# 1.6.0-rc.5 · Verification of the remaining world and rescue features

**Android Test candidate, code 63.** Production publication, protected key operations and hands-on Android acceptance are not part of this test package.

| Earlier advertised function | Difference in this candidate | Verified path |
| --- | --- | --- |
| Second EMS crew | Previously a label said the patient was accepted when the prop disappeared. The responder now walks, carries, loads the same prop, physically follows the city roads, unloads at hospital and reaches the receiving worker before success. Cancellation/failure and repeated requests have separate states. | [Reserve smoke: live road, actual touch, successful and failed cases, restart](RESERVE_SCENE_QA.md). No duplicate money or XP. |
| Fire reserves | Actual existing primary smoke or separate secondary source, now visible time progression and real assistance. | Same reserve native gate; losing/blocked paths cannot report success. Salary and player-work remaining are separate. |
| Reserve driving | Narrow initial turn steering correction for the reproducing cinema route; preserve physical obstacle/witness clearance. | Native cinema EMS, primary and secondary fire; older police and tow loops preserved. |
| Station report, doors and dispatcher | Existing usable police report and history remain. Physical board now reads live public duty/dispatch/nearby event and two short history items; it does not leak protected actor flags. The three doors have an actual visual transition, input gating, confirmation and same-door return. | Touch while moving and while stopped, no duplicate tap, persisted history and two real screenshots. |
| Optional district ДТП | An actual rare spontaneous bounded two-car case, with one damaged car, amber warning, nearby off-lane witness, same incident via radio and a viable passing lane. | [Expiry, actual parallel passing, natural occurrence and real radio touch](DISTRICT_COLLISION_QA.md). Distinct actual plates, one payout for the regular completed case. |
| Play release packaging | Verifiable Test package manifest, SDK, native ABI/16 KiB diagnostic and explicit release checklist. | [Prerequisites and current limits](GOOGLE_PLAY_READINESS.md). The JSON is evidence, not store approval. |

## Combined native gates

- Keep baseline 48 road vehicles, 70 walking capacity, 30 social slots and six world-state calls where applicable. Keep service role/taxi/rank/payments/save rules, strict parking, 144 driving HUD layouts, actual siren PCM/pixel regression and all older acceptance scripts.
- `service_interiors_smoke` checks 3 roles/12 workers/4 occupied beds, actual walking, same doorstep, report, engine, local collisions, real touch, live board, persisted history and moving-door lock. Actual rendered `interior_dispatch_board.png` and `interior_door_transition.png` must exist alongside all three rooms.
- `reserve_scene_smoke` covers primary and secondary fire, successful real EMS and interruptions (restart, hospital timeout and transport timeout) with unchanged wallet and XP.
- `district_collision_smoke` checks expiry and radio through the real scene; a longer deterministic natural replay is a supplemental check because spawning needs road room, two suitable actual vehicles and a safe sidewalk.
- `test_android_release_readiness.py` checks malformed metadata handling and test-package/API/ELF distinctions using synthetic non-APK fixtures. The Actions job inspects only its own signed APK, writes `play-readiness.json`, runs package/signer/CRC/payload gates, and publishes to the isolated branch. No AAB, upload or release signing workflow is exercised.

## Phone check and limits

Update over the verified previous Test APK without uninstalling. Verify one real EMS handover, one interrupted route and retry, both fire support types without bonus pay, a night siren, the police board and doorway while walking, and a nonblocking rare ДТП (or wait for a marked district item). Finish with a 20–30 min busy-city session and capture frame pacing/heat plus device/OS and graphics setting. Physical Android results are **PENDING**. Full clinical interactions, autonomously staffed civilian city careers and any more realistically violent mechanic are outside this candidate.
