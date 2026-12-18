# Private garage and dealership · verification

The private garage is at the physical «Маяк» workshop. Approach on foot, open «Потратить деньги», and select «Личный гараж и каталог». Its catalog offers five fictional models: a compact city hatchback, touring sedan, crossover, sports coupé, and economical wagon. They have distinct visual silhouettes/details and speed, acceleration, braking, handling, grip and energy-use settings. Mechanics use local game AZN; no external purchases.

- Own up to 20 cars at once, including separate copies of a model. Each has a unique plate, parking checkpoint, fuel and canister, and its own tyres, brakes and power upgrade. The garage list pages with touch buttons. A parked render body exists only for the selected car; driving it reuses the player's normal animated car actor; stored cars do not add traffic entities.
- «Вывести в город» makes a selected car available at its own saved parking coordinates, when safe; the minimap marker follows it. «На выдачу у Маяка» places it in a free marked workshop bay for 12 AZN if it was parked away (no moving transport trailer or later timer). An occupied bay or lack of funds blocks the transaction; there is no forced sale. Sell only after a separate confirmation, for the listed 60% base resale price. Upgrades are not reimbursed.
- Purchases, sales, upgrades, and charged delivery persist inventory, wallet and ledger in a single verified profile write. A failed write rolls back visible state and accounting. An old confirmation cannot charge again. Paid private refueling also rolls back on save failure. Receipts identify the plate.
- The old personal hatchback is not repurchased. Its legacy ID stays attached to accepted curb/public-bay parking, valid parts, tank (including explicitly zero) and carried fuel. Existing police garage and service vehicle desks are independent. Active private parking persists after a real exit. A mid-drive session restart still uses the last valid parking checkpoint rather than preserving arbitrary roadway coordinates.

## Native tests

```sh
for mode in world legacy; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated godot --headless --path . --script res://tools/personal_garage_smoke.gd -- "$mode" || exit
done
```

The test uses real Godot touchscreen events and a disposable profile. It proves five concurrent cars, confirmation/cancel/no duplicate ledger, actual save-failure rollback, body placement into a physical garage bay, per-car brake and tyre effects, real steering into a pump and exact paid top-up, legal parking, selection and restart, sale and legacy migration. Fixture placement puts a player near the actual garage and north pump; subsequent desk/pump/entry/parking actions use the normal game. The original personal parking and role/fuel suites also pass. Desktop rendering evidence is not an Android device result.

## Smartphone acceptance

1. Walk up to «Маяк», buy two different models, and verify both remain under «Мои машины». Reopen the menu at a second screen size and check the list fits.
2. Fit brakes to one car and tyres to the other. Confirm delivery to the marked bay, find the one visible car, and drive it. Use a fuel station; the receipt should include its plate.
3. Park at a lawful curb or marked bay. Switch models at the garage, then restart; compare their individual tanks, parts and saved positions.
4. Cancel a first sale confirmation, then perform a test sale once using disposable progress. Compare balance and the ledger and ensure the other car is kept.
