# QA v1.3 Regional Express

Date: 2026-12-12. Baseline v1.2 source Git blob beac065abd5e2c1aec1e58c13b927d3ecfbdafc2. v1.3 source blob ebb25faf212f4df32d9bb03e930939d12717aa13.

## Passed
- Chromium Canvas software 3D, portrait 393x800 and landscape 832x384; manual route through four stations (0,1,2,3,0), acceleration, braking, boarding, three camera modes and route dispatcher.
- Four virtual hours of offline simulation; all three residential districts delivered workers. Population conservation checked per district (72,30,30) and overall (132); no capacity overflow. Corrected distant district starvation by reserving boarding capacity.
- Storage-shim save/restore, three legacy v1.2 migration situations (outbound, return and at station), preserved money and upgrades; release UI smoke test without test diagnostics. No uncaught JS errors during tested paths.
- APK ZIP CRC, DEX SHA-1 and Adler32, APK v2 signature and content digest, unchanged prior signing certificate/package, versionCode 4 / versionName 1.3 and embedded release HTML verified. APK SHA-256 0200d78d809316ec5acd70b5dc8a641de7d4c7fbef77b502761712db261d0d72.
- APK blobs for v1.0–v1.3 verified against original local Git object hashes before committing. Signing keys excluded.

## Pending and limitations
- Physical Android installation/update, native persistence, hardware WebGL and real-device performance remain untested; no SDK/Gradle rebuild. Cab remains a perspective view with HUD overlay, assisted stops and simplified distance/speed.
- Two extra districts and stations reuse the existing passenger loop; no second passenger train or dynamic routing. Fixed populations and provisional economy balance. Truck driving is next.
