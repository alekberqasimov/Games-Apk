# Traffic Police Test 0.18.5, version code 34

## Automated checks

Run the Godot editor import, then run the game with `--headless -- --smoke`. The Android workflow checks for script failures as well as the completion markers.

- CUSTODY_SMOKE_OK covers the evidence gate, touch hit regions on three tablet widths, restraint, stationary boarding, the five-second intake, journal rollover, and one delivery award.
- DRIVER_CUSTODY_RELOAD_SMOKE_OK sends a driver through the tablet and round-trips a ConfigFile. The reconstructed scene must hide the original driver and reject a second award.
- STATION_ROUTE_SMOKE_OK uses five starting positions on an empty road graph, including a start past the entrance. It checks continuous motion, road boundaries, final speed, station distance and junction release.
- DEBT_SUPPORT_SMOKE_OK and PURSUIT_SMOKE_OK keep the five-second backup path for citizens and drivers. Existing traffic and priority checks run separately.
- Preview frames 32 through 35 show the choice, escort, intake and journal on a scripted scene.
- The build verifies both ARM libraries, the Godot scene, the compiled custody script, the manifest, the test certificate, CRCs and SHA-256. The ZIP holds exactly one matching APK.

## Traffic regression

From the Godot project folder run `godot --headless --script res://tools/traffic_route_smoke.gd -- --traffic-qa`. Each new scene launches with 48 vehicles and 34 pedestrians. No player profile is read or written. The test takes over manually once, re-engages assist, checks the vehicle and pedestrian footprints after each traffic step, and requires a full stop near the entrance within 200 simulation seconds. The officer must then be able to exit and complete a single intake.

| Starting lane | Siren | Before the fix | After the fix on Godot 4.8 |
| --- | --- | --- | --- |
| 0 | Off | Arrived | Arrived |
| 38 | On | Held behind the lead car | Arrived |
| 57 | Off | Blocked at the start of a turn | Arrived |
| 92 | On | Held behind the lead car | Arrived |

These are deterministic routes. They do not guarantee a clear path in every traffic arrangement. The Godot 4.4.1 build repeats all four and requires CUSTODY_TRAFFIC_SMOKE_OK before export.

## Android acceptance still required

1. Update Traffic Police Test 0.18.2, 0.18.3 or 0.18.4 in place. Check balance, rank, control mode and previous protocols before starting a shift.
2. Confirm that a debt alone never enables detention. On a wanted citizen, use the document and database checks, then choose either backup or personal delivery. Verify the two buttons have separate touch areas.
3. Board beside a stationary patrol car. Try manual driving and the optional station route with traffic. Check manual takeover, congestion, lane reset and return to the station. The route does not grant a reward on arrival.
4. Walk to the blue entrance marker with the vehicle within 17 m. Submit the intake and wait five seconds. Confirm a single journal entry and the actual increase, capped at 100 reputation.
5. Close and reopen during a trip. The person reappears beside the officer for escort because world coordinates are regenerated. Repeat boarding and finish once. Reopen again to check that reputation and the record do not duplicate.
6. Check frame pacing and touch response on the target Android phone. Door motion and independent prisoner transport by the backup crew remain future work.
