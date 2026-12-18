# Fuel stops and vehicle range

## Baseline and change

Native reproduction from the mechanical baseline at `91d2f7ac` (v1.6.0-rc.3): an empty police car moved **2.58 m** under the live manual controls; the old driving-settings refill returned the gauge to **100%** on a public road without changing a zero balance. Fuel now measures distance, the refuelling action checks the vehicle's bay and stop, and the only normal sale uses the existing AZN wallet and expense ledger. The northern, western and eastern bays have an amber marked pad, visible pump/sign and corresponding minimap symbol. Each saved personal and service vehicle tank is isolated.

A genuinely empty tank prevents both manual and automatic movement and lane reset, but does not block a correct fleet handback or resignation. A stranded driver can leave at a clear door, walk to a pump, buy a 5 L canister, and return to their same vehicle and call. A player who cannot pay for a canister can walk to the pump for a 2 L non-resellable reserve. A cashless player who runs out while already at a pump has a pedestrian reserve option too. All prices and mechanics are for the game only.

## Native verification

Tests use a fresh disposable profile, instantiate `main.tscn`, inject native screen touch down/up, and drive/walk through the live collision and motion code. The isolated fixture stages the crossing of hard-to-reach conditions (e.g. an empty tank or known parking pose); the actions themselves are not mocked.

- `FUEL_WORLD_OK`: drive into all three actual bays, fuel burn by distance, live price and exact debit/ledger, full-tank double-tap and cashless partial-fill fences, running and newly activated autopilot fence, manual/reverse/reset fence, walk to a pump and back, old free shortcut blocked, lawful empty handback, separate tank persistence, and legacy gauge migration.
- `FUEL_SERVICE_OK` for taxi, EMS and fire: hire in-world, genuine active assignment, checkout vehicle, cashless empty pump recovery, restore same vehicle and assignment; taxi and civilian scopes do not acquire other roles' fuel state.
- Prior native gates also passed locally: all four `EMPLOYMENT_LAUNCH_OK`, `TAXI_ALL_ROADS_OK` (48 moving cars), `EVENING_TAXI_OK`, `PUBLIC_SERVICES_OK`, `PROFILE_COMPAT_SMOKE_OK` with a stock RC3 profile, and `CITY_SPACE_OK` (reciprocal collisions/12 bays), `DRIVING_HUD_SMOKE_OK` (144 layouts), `SERVICE_SIREN_YIELD_OK` (all service colours and civilian gate). Local standalone engine physical Android performance and touch remain unverified.

## Play-test steps

1. Hire for any service or use a personal car. Find an amber fuel icon, e.g. on the east side of the central north–south road, north of the centre.
2. Drive slowly into the marked bay, align with its length and stop; the contextual button shows litres and AZN. Tap once. Compare the tank and wallet; Wallet → expense ledger should list the station by name. The same button away from a station must not replenish the tank via the driving settings.
3. If dry away from base, tap the walking option. Follow the minimap marks on foot, obtain a canister or emergency reserve, return to the original vehicle, then use the contextual action. Confirm the original call is still available. Fleet handback at the right base does not require fuel.
4. Restart in a disposable profile. Purchased supplies and tank levels persist. Live stranded-world positions do not persist across restart; the pre-existing profile flow restores the session at its base, not at an arbitrary roadside coordinate. No tow service is claimed.

## Repeat command

```sh
for scenario in world taxi medical fire; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated godot --headless --path . --script res://tools/fuel_stops_smoke.gd -- "$scenario" || exit
done
```
