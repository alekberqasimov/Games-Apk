# Evening taxi Test acceptance

1. Existing Android Test only: install over 1.0.0-rc.2 without removing the old app. Check that old career, garage and control settings remain. Official and obsolete differently signed packages are not a supported in-place update.
2. End a police shift or finish any accepted case and take an unpaid break. Walk to the yellow depot across from the police station. Start the taxi from the actual button; see the cinema, market and lit frontage at dusk. Clock Square uses the game's time, not wall time.
3. Stop at the marked pickup, tap to collect; drive manually or use Auto to the correct curb and drop off. No payout on pickup or while moving. Complete the three orders, check receipts and balance, and hand back the car at the depot. Police salary/shift time must not advance on the break. Outside the job the original siren, radio and tablet still work.
4. Close and reopen mid-fare, including background/resume. A safe return to the depot is expected, with the *same* outstanding trip/total. If every spawn slot is blocked, the shift ends without losing completed earnings. Do not delete the app to test persistence.
5. Test 20–30 minutes with radio/steering/pedals unchanged, landscape cutout, Low and normal settings, dusk and night, busy junctions. No real-device frame-rate or stable-release claim is implied by CI.

Automation: `evening_taxi_smoke.gd` exercises the Godot scene, touch events, route traffic, wrong curb and moving cutoffs, three exact wallet transactions (+18/+26/+38), reload, return and replay. The optional `--all-taxi-roads` path also takes the full set of first-round journeys on the actual nav/traffic simulation. The ordinary police native and CI renderer/export gates still run.
