# RC8 Android Test · roadside fuel and the second park

This is an in-place Test candidate for the same package and certificate on Android 7+; it does not replace RC7 or the older Android 5/6 RC5 package. Neither a Google Play upload nor production signing is part of this build.

## Things to try on a phone

1. **Fuel request:** park safely on an ordinary road apron away from a marked pump and let that car reach 0 L. Wait until stopped, then use **Подвоз · 12 AZN**. Watch the service truck approach on roads, check that the wallet stays unchanged until the worker arrives at the car, then verify exactly +5 L and −12 AZN. The worker goes back to its truck, which returns independently. The player does not teleport, get police priority, or finish its current assignment.
2. **Unavailable or interrupted service:** try with the approach occupied or with less than 12 AZN. The request should explain why it cannot complete and not debit anything. Cancel an outstanding order or restart before delivery; neither should create a paid receipt. Settings **Запас 2 л** and walking to the pump/canister remain separate options with their existing paid/free limits; the ordinary marked pump remains the right choice when parked there. This update supplies fuel, not a tow.
3. **Lantern Garden:** find **Сад фонарей** on the east side (lantern symbol on the map). From the public sidewalk, use the marked entrance, walk around the pool rather than through it, observe the seating/conversation and movement, and return by the same public entrance without crossing barriers. Compare day and night in **Low**. Later visit the former Western Park; it remains present and keeps its previous scenarios.
4. **RC7 compatibility:** stop police/ambulance/fire on a normal road; **Выйти** and **Сесть** should preserve the vehicle and current work. **Завершить смену** is still independent of parking, and **Уволиться** is still a separate confirmation at the employer. A saved profile, police earnings, purchased vehicles and learned graphics preferences must carry forward without resetting.

## Candidate evidence boundaries

The native acceptance tests start the real scene, actuate touch controls and use the actual physics/routing abstractions. The separate OpenGL pass captures the original park plus the new park at day and night in Low. Android tests cover the exact signed APK, the manifest/Test key and arm64 ELF/ZIP layout; they do not prove Android phone installation, a 16 KiB Android runtime, or a thermal/FPS result.

Detailed game-native checks: [Roadside transactions and routing](ROADSIDE_FUEL_QA.md) · [Lantern Garden geometry, groups and walk path](LANTERN_PARK_QA.md).
