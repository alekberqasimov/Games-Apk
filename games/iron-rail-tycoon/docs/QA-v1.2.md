# QA v1.2 Train Drive

Date: 2026-12-12. Baseline browser HTML Git blob e460577cb86b8059021ab293dd7a5346b3807ffc; v1.2 release blob beac065abd5e2c1aec1e58c13b927d3ecfbdafc2.

## Passed
- Chromium at 393 x 800 and 832 x 384 with Canvas software renderer. Cab, chase and overhead cameras; manual full traction, stopping, doors, delivery, population conservation (72), four-hour offline processing, save and restore with a localStorage shim. No uncaught JS errors in the test sequence.
- Real screenshot inspection. Corrected perspective terrain ordering so ground does not obscure rails; clipped triangles at camera near plane. Distant mountain/forest scenery is visual only.
- APK ZIP CRC, DEX SHA-1 and Adler-32, v2 content digest and RSA signature, same package/activity and retained development signing identity, release HTML payload; versionCode 3, versionName 1.2. SHA-256 a186b9f82cc9b0e03828e84e9a9e98776c434571e91d812b7be6aad02eb3cd82.

## Pending / limitations
- Localhost and WebGL blocked by the browser policy. Both attempted browser modes used Canvas fallback. Hardware GPU path, native Android WebView storage, actual install/update and frame rate remain unverified; no emulator/SDK Gradle build run. Storage shim is not native persistence testing.
- Cockpit is an overlay on a perspective view attached to the locomotive rather than a fully modeled cabin interior. Distances and speed are simplified; station stops still use braking assistance. Software triangle sorting can show overlap artifacts. No new routes or drivable trucks yet.
- Binary APK and screenshots supplied separately; GitHub binary upload remains pending. Never commit signing keys.
