# QA v1.2.1 Massive Economy

Date: 2026-12-13. Baseline v1.2.0 5a84e2f2fd4cacc4019257ad72f7fec8feb32591. No changes to passenger or freight route geometry or shared-block reservation. Upgraded capacity numerically instead of increasing physical train length.

## Implementation
Independent twelve upgrade levels, prices grow with level; +1/+5/+10 purchase exact requested count unless level cap reached; MAX buys greatest affordable number, never negative balance. Five wagons physically retained. Engine levels remapped from 1–5 to 1–100; top speed no greater than v1.2.0. Station capacity and demand, freight stock and material warehouse grow. Mine ore enters materials via delivery; forest and quarry directly supply shared warehouse for this interim prototype. Factory uses 2 input units per output unit; stocks capped, no resource creation from nonexistent input. Materials available for future construction but cannot yet build or spend them manually. Simulated production stops when simulation paused/hidden. No offline earnings.

## Browser tests
- UI smoke in 393x800 portrait and 832x384 landscape: train switching, map, cab, both trains, economy menu and tabs. Compact HUD balances and sticky close button added after initial smoke; final economy regression rerun.
- Passenger regression with initial capacity: 25 legs, 552 passengers, 12078 coins, 3 wagons, 6 stations, all 3 missions, 8 distinct routes visited, max occupancy 30.
- 30 simulated minutes, five wagons each, max engine but initial capacity: 96 passenger/71 freight legs, 2794 people/2845 t, 118816 coins, 3 wait events, 649.2 s simultaneous motion; 18000 sampled oriented car bounds checks, zero observed overlap, zero early block releases. Not a formal proof of all geometry.
- Bulk purchases: all 12 upgrades reached 100; exact sum debited, MAX refusal at cap and insufficient funds, exact affordable three-level purchase for 369 coins. Capacity 1040 people/1545 t, 10000 per material, stock cap 2436, queue cap 1010. 
- Level-100 30-minute stress: 93 passenger/71 freight legs, 65745 passengers and 109695 t; max loads 1040/1545; 12813 simultaneous-motion samples at 0.05 s; 360 sampled state validations, 0 invalid and no double block occupancy. All five materials reached 10000; ledger conserved ore and stone (30000 received - 20000 consumed = 10000 remaining), steel and cement 10000 each. These are accelerated deterministic simulations, not production benchmarks or actual gameplay session.
- Legacy schema 1 freight migration, schema 2 preservation of cash and cumulative counts, engine remap 5→100 and 3→51, schema 3 exact reload/resume, conflicting block save rejected and inconsistent ledger rejected. Browser storage shim, not actual Android persistence.

## APK
VersionCode 5/versionName 1.2.1, az.demo.railways, signer a6b80f575ce00413edfe592949137d0cb61870d2fc2242d317605943076ba73e. Reused minimal native wrapper, updated version and exact HTML, independently verified APK v2 RSA signature and content digest, CRC, DEX checksums, package/version, exact embedded source. APK SHA-256 12a3ba57889d5070f5783973bb765802539df6150cdb42ffd1e80a34f603c4bf, blob 20ba96141174fd4e8563c70c7ba3183ce4deaae7; ZIP SHA-256 9f570396fbfd449dcd050e2ba28362fbb2aba420d45a2ebadfc25973de444bf2, blob bd1b7568dc1f4555d6aec0e060dc3eb7493ddc88; source 4869b0874c36471e89cf05f98913dc31c491baf4. Native install/update, actual device sound, WebGL/FPS, native storage and standard Android SDK rebuild not tested. No private keys in artifacts. Publish both and verify exact paths in main before delivery.

## Next
v1.2.2 land purchase and infrastructure, material/coin debit and map placement checks. General interlocking, manual switch and reverse/shunting still pending.
