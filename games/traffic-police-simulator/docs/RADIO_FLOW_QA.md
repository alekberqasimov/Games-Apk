# Live radio input and focus

Exact RC8 (scaled native mobile touch) reproduced:
- Closing the police radio left the already-eligible job desk hidden until a later HUD refresh.
- A dispatcher request selected an actual road incident, but unexpectedly dismissed the radio while the ambiguous request/accept label did not change.
- A stale world callback accepted the outstanding offer after shift authorization had ended.

The radio now updates world controls when it opens and closes. Asking the police dispatcher keeps the screen open; its label changes from **Запросить вызов** to **Принять вызов**. A second distinct tap accepts that exact real incident and returns focus. The existing EMS/fire accept, status, reserve and handoff paths stay on their real working systems, with accepted jobs still protected from duplicate issuance. The stale authorization guard only blocks _new_ acceptance from the offered phase; it does not finish, reprice, or clear an accepted job. On-duty civilian vehicle and tablet/settings restrictions are unchanged or enforced at the modal entry boundary.

## Native regression
```sh
for role in police medical fire; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated godot --headless --path . --script res://tools/radio_flow_smoke.gd -- "$role" || exit
done
```
The test hires at the real world desk, starts the correct duty, uses touch on a 760 × 428 viewport, scrolls to the actual row and accepts via the native modal. It asserts immediate close/focus, same dispatch identity and no extra award. Independently running stock RC8 using the test's `police baseline` mode logs the before-state. Physical Android remains unverified.
