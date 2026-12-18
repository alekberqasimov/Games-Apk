# Empty-tank recovery · RC7

## What the player can do
- **At a station:** drive into the painted bay, face along it, and stop. Either its normal HUD button or Driving Settings can buy fuel even at a literal **0 L**. The button now recognises the marked bay rather than requiring its centre; the charge and litres are shown before purchase. The approach hint helps distinguish the pump bay from the adjacent road.
- **Away from a station:** stop, open **Настройки** while in the driver's seat, and tap **Запас 2 л**. The price is **3 in-game AZN**. If the wallet cannot pay, the entire profile can use **one** no-cost reserve. The game returns to driving controls after success. There is no artificial wait, teleport, tow-truck promise, call progress, or XP.
- A car can use the in-settings reserve only once until a paid station purchase of at least **8 L** in one fill. The small refill and the one-time free reserve are persisted; a reload or car switch does not restore the free reserve. An existing owned canister is used first. If the reserve is unavailable, the original on-foot station and canister path remains available.
- Purchases and reserve claims are atomic with their fuel and wallet checkpoints. Failure to save restores the balance, tank, and claim. Personal-car tanks, canisters and part settings stay separate. Parked cars have no remote refill from a garage or on foot.

## Evidence
Exact RC6 through native mobile touch: a correctly centred stopped car at 0 L reached 45 L, but using the old driving settings at 0 L away from a station left the car on foot with the tank unchanged. The new tests assert the paid path at the edge of the actual painted bay, stopped/moving gates, a blocked write rollback, paid and free roadside use, no repeat after reload/cross-car change, real motion afterward, and an independent service vehicle/assignment state.

```sh
for scenario in paid cashless police taxi medical fire; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated godot --headless --path . --script res://tools/fuel_recovery_smoke.gd -- "$scenario" || exit
done
```

Open Driving Settings on a phone with the vehicle stopped and the tank at 0 L in a disposable profile. At a marked pump, check the quote and receipt; away from a pump, check that the 2 L action keeps the car and enables movement without closing a job. Then exhaust the reserve and see that another is not offered until the stated rearm condition. Physical Android test and sustained performance are pending.
