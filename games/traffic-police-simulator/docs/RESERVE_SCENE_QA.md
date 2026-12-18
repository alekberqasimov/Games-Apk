# Emergency reserve scene verification

## What changed
- The second ambulance answers its own radio and drives the same collision-checked roads. A guest approaches a visibly separate second patient, carries the **same** game prop to the ambulance, then drives to its marked hospital bay. The stretcher comes out and is carried to a visible receiving staff member. Pickup, load, handoff and completion are separately logged after those actions.
- A second fire crew now works on a separate visible smoke source with timed world feedback. The primary fire help command works at the original smoke position, visibly reducing the smoke. Assistance shortens the player's remaining primary work without completing the employee's job or awarding a separate payment.
- A specific incident/command has one completion, preserved in the profile. Restart while loaded removes transient cargo and records interruption instead of pretending the patient reached hospital; the same active call may be requested again. Arrival and handoff timeouts never generate a completion, reward, or XP. A failed reserve can still return where roads allow.
- Existing police, taxi, EMS tow, no-duty/role safeguards, and primary-job wallet rules remain. Nothing here awards cash or XP for an NPC reserve job.

## How to verify on a phone
1. Join EMS, check out its vehicle, accept an own-service call, and ask the service radio for a second crew. Watch the reserve vehicle, second patient and worker near the event; its ambulance leaves with the patient. Check the hospital's second bay for visible reception. In radio history, check pickup, loading, transfer and the single hospital acceptance.
2. Join fire and accept a call. Ask for the second crew to see a separate smoke source, or choose **Помощь на основном очаге** to see progress at the original source. The player's later completion remains available; the reserve itself credits no money or XP. Ask for the same already completed help again on the unchanged incident; it should not be available.
3. Repeat after restarting while the second patient is in transit, using a disposable profile. A historical interruption should appear, with no fresh payout or patient acceptance. The call can be retried.
4. Smartphone GLES/audio/thermal/device performance is not covered by the desktop simulation/test.

## Native regression
`tools/reserve_scene_smoke.gd` injects real touch/down-up/scroll handlers and lets the reserve drive, navigate, walk, load, park and unload without pose injection. Its fixtures only select an existing dispatch index or controlled timeout. Test profiles are isolated.

```sh
export TRAFFIC_QA_PROFILE=isolated
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- medical "" 1
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- medical "" 1 restart
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- medical "" 1 hospital
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- medical "" 1 transport
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- fire "" 0
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tools/reserve_scene_smoke.gd -- fire fire_help 2
```

The same scenario on RC4 never observed the second patient entering or leaving the ambulance, despite the old "accepted" radio message. Desktop OpenGL capture can verify the new reserve actor/prop/marker visually; it does not substitute for Android.
