# Paid roadside fuel delivery

With a truly empty tank away from the painted pump, stop in a legal road location and use **Подвоз · 12 AZN** below the minimap. The civilian service starts at its own north maintenance apron, separate from the player fuel bay and approach, using the same lane, signal, vehicle, pedestrian and parking collisions as city traffic. It does not use a siren or move the player's car. The truck parks nearby; its worker carries a game prop to the driver's vehicle, then transfers **5 L**. The game charges 12 AZN only at that completed transfer and records the transaction with the exact fuel and settlement ID. An obstructed parking lane can be passed by pulling into a verified shoulder *before* the queue; if no safe branch works, it reports inability rather than calling delivery complete.

While the truck en route or the worker is approaching, the same button cancels the service. Cancelling while the truck is turning lets it clear the junction before giving up its reservation, subject to a bounded safe failure. If the player exits, drives off, changes role/vehicle, fills another way, or cannot pay at delivery, the request ends without a charge. Restart cancels unpaid requests; successful deliveries persist exactly once. A blocked save rolls back tank, money and journal. A truck returning from a completed delivery waits on the shoulder if the stranded car still blocks the lane, otherwise follows its actual return route; an unresolved blocked route is reported. This is paid fuel, not a tow, automatic job completion, free reserve, or taxi income.

A genuinely dry vehicle can still use the RC7 settings reserve or walk for fuel, as before. A normal marked pump still supports paid filling at literal zero.

## Native acceptance
Run each in a fresh disposable XDG profile; the test injects actual touch and runs the same city traffic. It may stage the player's starting position or a synthetic obstacle/failure, but never moves the truck onto its route.
```sh
for scenario in success service queue deny restart cancel crosscancel blocked savefail ownreserve cashdrop; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated godot --headless --path . --script res://tools/roadside_fuel_smoke.gd -- "$scenario" || exit
done
```

- `success` and `service` require visible drive and worker travel, receipt and fuel exactly once, a saved delivery after fresh restart, and a real return or explicit bounded blockage. `service` uses an accepted live EMS assignment, verifies the same outgoing service and target with the patient still outstanding, including upon reopening.
- `queue` exercises a successful earlier shoulder stop and a blocked return with the client still occupying the original lane.
- `crosscancel` cancels during a true reserved connector, verifies ownership lasts through clearance and no reservation leaks. The other negative cases never produce any delivery receipt or unearned fuel.
- On a phone, also check a stationary 0 L car has a usable touch target on the small HUD, follow the yellow truck to the final stop, confirm the role/job didn't change, then free the lane before following it home. Physical Android play and long-session heat remain unverified.
