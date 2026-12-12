# QA v1.5 Rail Operations

Date: 2026-12-13. Prior source v1.4 blob e37a4d7fb2d2ea630f90c6ee3d94fe13151fe37e; new source de017a5bf363caecf9533cb2e1203584aabb47c0.

## Verified
- Software-rendered Chromium 393x800 and 832x384: three trains, manual selection, branches, throttle/brake, doors, cab/chase/map/platform, swipe and recenter. Actual screenshots inspected. Procedural cabin meshes and trackside speed boards visible.
- Regression: four virtual hours, all five districts and 192 residents conserved, capacity respected, both regional branches visited. Legacy v1.3 and v1.4 save migration and new save/reload using localStorage shim.
- Operational tests: red before station exchange, green after service; clean manual regional leg yields exactly $25 and no violation; overspeed leg increments violation and receives no bonus. Persistent log and controls exercised. Automatic 1,200-second simulation measured zero maximum speed-zone exceedance after correcting braking lookahead. Freight sells ore after an offline period even with manual throttle zero.
- Horn and sound toggle UI executed; audible output not independently checked. Release HTML smoke test opens fleet/cab and log without uncaught errors, diagnostics removed.
- APK ZIP CRC, DEX SHA-1 and Adler32, v2 signature and content digest, embedded HTML, same certificate as v1.4, package unchanged. versionCode 6, versionName 1.5. SHA-256 f22a51ad9be22e9f0ed22d5ca58148d9d1a448643db40585a4293e59ff2138f0. APK Git blob bf85953a7e2761d3d776e59426c3bd46630b3b4c.

## Limitations
- Android native install/update, WebView localStorage, hardware WebGL, device performance, audible output and a conventional Gradle rebuild have not been tested. Development-signed APK reuses the previously built native wrapper.
- Cab is a stylized procedural mesh attached to the camera/locomotive frame; exterior meshes unchanged. Passenger models represent groups. Signals indicate approach/service, not track occupancy or collision prevention. Distances and braking are gameplay abstractions. Freight still uses simplified direct traction. Bridges, tunnels, realistic timetable, continuous engine/rail sounds, truck and walking are not implemented in this version.
