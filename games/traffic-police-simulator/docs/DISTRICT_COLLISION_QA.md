# Optional two-car district incident

This minor event does not simulate a crash impact or injury. It waits for two eligible civilian cars already traveling in the same lane of a divided avenue, outside intersection connectors and with a usable parallel lane in the same direction. Both regular vehicles retain their ID, plate, pose and collider; no extra traffic is spawned. One bumper carries bent trim and two pulsing amber lamps. A witness is placed on a checked sidewalk, clear of the lane envelope, parking forecourts, crossing approaches and existing plaza movement. The witness participates in ordinary person collision checks without changing the 70 crossing walkers or 30 plaza slots.

The background scan starts after 75 simulated seconds outdoors and permits one such collision at a time, still under the normal cap and district exclusivity. After occurrence the next collision is eligible only after 175 simulated seconds; after cleanup the district cools down for 120 seconds. If not offered to the police dispatcher, the event concludes after 24 seconds; its marker fades in the last 3 seconds. It reduces only upstream speed on the occupied lane, not the passing lane. Vehicles approaching from another block prefer its clear parallel lane rather than queue into the junction.

When an available officer is nearby, the existing dispatcher may offer that exact live scene. An on-duty officer can also request it through the ordinary radio. The existing on-scene two-car workflow records both plates, shows one applicable decision and applies only the normal single reward after the report. Ignoring, declining or timing out safely releases the appropriate vehicles; completing clears them through the existing two-car dispatch workflow. The side event timer cannot prematurely remove a police call once the dispatcher owns it. Cleanup removes its witness from live contact lists before freeing the witness, marker and bumper pieces.

## Native regression

Run from the Godot project folder. Use a fresh isolated profile for each mode. Check for script errors in addition to completion markers.

```sh
for mode in expiry radio natural; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated \
    godot --headless --path . --script res://tools/district_collision_smoke.gd -- "$mode"
done
```

- `expiry`: controlled physical starting poses on the real lane graph; existing civil sedan passes on the unobstructed lane while both collision cars stay fixed; mesh/plate/amber/witness, cooldown, no reward and no leftover contacts.
- `radio`: real touch hire and check-in, radio offers the exact pair; all physical on-scene dispatch steps and exact two-plate single payout plus route ownership after ordinary event expiry.
- `natural`: move only the player fixture to the northern ring; never seed or reposition any car. Native full traffic and automatic event scanning produced a genuine pair in the North neighborhood at simulation tick 8780 (439 s).

Local engine was Godot 4.8. These are node-visible and native simulation checks, not a rendered Android capture, phone performance or device acceptance.
