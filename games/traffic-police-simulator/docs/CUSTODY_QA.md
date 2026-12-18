# Traffic Police Test 0.19.0, version code 36

## Automated checks

Run the Godot editor import, then run the game with `--headless -- --smoke`. The Android workflow checks for script failures as well as the completion markers.

- CUSTODY_SMOKE_OK covers the evidence gate, touch hit regions on three tablet widths, restraint, stationary boarding, the five-second intake, journal rollover, and one delivery award.
- DRIVER_CUSTODY_RELOAD_SMOKE_OK sends a driver through the tablet and round-trips a ConfigFile. The reconstructed scene must hide the original driver and reject a second award.
- STATION_ROUTE_SMOKE_OK uses five starting positions on an empty road graph, including a start past the entrance. It checks continuous motion, road boundaries, final speed, station distance and junction release.
- DEBT_SUPPORT_SMOKE_OK and PURSUIT_SMOKE_OK keep the five-second backup path for citizens and drivers. Existing traffic and priority checks run separately.
- Preview frames 32 through 35 show the choice, escort, intake and journal on a scripted scene.
- The build verifies both ARM libraries, the Godot scene, the compiled custody script, the manifest, the test certificate, CRCs and SHA-256. The ZIP holds exactly one matching APK.

## Traffic regression

The [0.19.0 timing report](CITY_FLOW_QA.md) covers both 20 Hz and 60 Hz physics tests. Append `--physics-60` after `--traffic-qa` to select the latter. The following table records the earlier station fixes.

From the Godot project folder run `godot --headless --script res://tools/traffic_route_smoke.gd -- --traffic-qa`. Each new scene launches with 48 vehicles and 34 pedestrians. No player profile is read or written. The test takes over manually once, re-engages assist, checks the vehicle and pedestrian footprints after each traffic step, and requires a full stop near the entrance within 200 simulation seconds. The officer must then be able to exit and complete a single intake.

| Starting lane | Siren | Before the fix | After the fix on Godot 4.8 |
| --- | --- | --- | --- |
| 0 | Off | Arrived | Arrived |
| 38 | On | Held behind the lead car | Arrived |
| 57 | Off | Blocked at the start of a turn | Arrived |
| 92 | On | Held behind the lead car | Arrived |

These are deterministic routes. They do not guarantee a clear path in every traffic arrangement. The Godot 4.4.1 build repeats all four and requires CUSTODY_TRAFFIC_SMOKE_OK before export.

## Backup transport regression

Run `godot --headless --script res://tools/crew_transport_smoke.gd --quit-after 3 -- --traffic-qa` from the project folder. Require CREW_TRANSPORT_SMOKE_OK and a clean log. The fixture uses a citizen and a driver through the case UI, then queues a third record while both units are busy. It checks all twelve door pivots across the three fleet models, opening direction, rapid closure when moving, a stationary pickup, continuous movement, return within 17 m of the station, the live journal and restoration. Capture frames 36 through 38 show the doors, a staged boarding and the journal.

On the historical 0.18.6 Godot 4.8 run, 48 vehicles and 34 pedestrians remained in the scene. The first two cars reached their pickups at 179.55 and 195.00 simulation seconds. All three cases finished at 477.10 seconds. These times describe one traffic pattern. The field handoff was confirmable at 5 seconds in both cases. The player was free to continue after confirming.

Separate isolated profiles checked upgrades from 0.18.2 and 0.18.5. The first preserved the balance, rank, settings, protocols and debts across a personal delivery. The second kept an old backup record closed, resumed a new crew trip before and after boarding, and ended with exactly one new entry and 15 detention points. The extra five points are for correct personal deliveries only.

## Android acceptance still required

1. Update Traffic Police Test 0.18.2, 0.18.3, 0.18.4, 0.18.5 or 0.18.6 in place. Check balance, rank, control mode and previous protocols before starting a shift.
2. Confirm that a debt alone never enables detention. On a wanted citizen, use the document and database checks, then choose either backup or personal delivery. Verify the two buttons have separate touch areas.
3. Board beside a stationary patrol car. Try manual driving and the optional station route with traffic. Check manual takeover, congestion, lane reset and return to the station. The route does not grant a reward on arrival.
4. Walk to the blue entrance marker with the vehicle within 17 m. Submit the intake and wait five seconds. Confirm a single journal entry and the actual increase, capped at 100 reputation.
5. Close and reopen during a trip. The person reappears beside the officer for escort because world coordinates are regenerated. Repeat boarding and finish once. Reopen again to check that reputation and the record do not duplicate.
6. Check frame pacing and touch response during entry, exit and loading. Start moving while a front door is open. It should close promptly.
7. Confirm a backup handoff, resume patrol and check the yellow unit marker. Open the detention journal while the crew drives, then check the delivered status. Repeat with both crews busy. The next case should wait without locking the player.
8. Restart during a backup trip. The city is rebuilt and the assigned car may change. A boarded passenger should go directly to the station. Verify that the original case stays closed and the station bonus is absent.
