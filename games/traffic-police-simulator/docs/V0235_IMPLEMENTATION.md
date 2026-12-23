# Traffic Police Simulator v0.23.5: 23.3-23.5 integrated gameplay batch

Implementation source branch: traffic-police-v0.23.5. Development test build; NOT an official release until CI passes.

## v0.23.3 — Orders to AI patrols
- Lieutenant and above: retain district reassignment for available ambient patrol cars.
- Captain and above: additional on-foot escort duty, and explicit recall. Existing ambient patrol car is marked in the scene; route is computed through RoadNetwork/NavigationAssist without teleporting.
- Escort begins away from station, routes an existing free unit to a safe road edge near the station, and can complete only when both player's patrol car and the marked NPC actually arrive in the station area. Time limit 240 s; completion grants one verified dispatch payment (75 AZN, 25 XP), limited by reputation claim id per shift.
- Cancelling returns the unit to its original patrol goals; transport and incident NPC counts remain unchanged. This is a **basic single-unit escort**, not an elaborate multi-car convoy or fleet-wide command center.

## v0.23.4 — Genuine motorcycle mode
- Seventh garage vehicle: `Мотопатруль ДПС`, unlocked at rank 4, with style 3.
- Dedicated original procedural mesh: narrower two-wheel chassis, front/rear wheel rigs, rider, helmet and service lights. Dedicated hull dimensions, wheelbase, acceleration and handling; existing cars unchanged.
- Personal prisoner transport unavailable on the motorcycle; use regular patrol vehicle or support unit.
- Escort described above is a motorcycle-independent police mission. The motorcycle uses the current driving UI (steering modes, pedals, brake, recovery) and existing collision checks. No claim of real-world motorcycle suspension physics.

## v0.23.5 — Presentation, build and QA
- Motorcycle-specific visual silhouette, police lamp effects, visible rider; yellow 3D escort marker; field buttons for patrol district/escort/recall; extended garage row layout.
- Existing 15-rank epaulettes, uniforms and career tablet preserved.
- New fleet and escort-control smoke assertions; original city, route and safe-area regression tests retained.
- Android versionName 0.23.5, versionCode 42, same package ID and public test signer as preceding TEST APKs. Separate experimental branch and build path.
- Verification **pending** until GitHub Actions and actual Android device tests. Work still not included: complex convoy AI, motorcycle leaning/suspension dynamics, multi-crew dispatch headquarters.

Acceptance tests: create officer at rank 9, accept escort away from station, drive to station alongside marked unit, verify only one reward; cancel and retry; verify collision guards; test selecting motorcycle at garage and regular vehicles afterward; attempt detained person transport on motorcycle; check save migration, APK signer and Android layouts.
