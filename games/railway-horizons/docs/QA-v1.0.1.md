# QA v1.0.1 Visual Experience

Date: 2026-12-13. Baseline v1.0.0 source 16f288fbb14a4616ac197ba1c3fe6db8a13c7ad8. This is visual and camera refinement, not a new feature expansion.

## Implemented
- Close/far follow views and whole-consist framing, full same-scene 3D map, camera reset, corrected drag scale/sign and preserved follow zoom. Compact transit panel hides unavailable purchase actions, approximate remaining-time display (not exact ETA).
- Decorative woodland clusters/fields/ground details placed through existing clearance checks, platform edge markings within existing footprints, locomotive roof and headlight details. Station people raised to platform height; distant visual figures capped without changing queue counts.
- Canvas static ground projection cached in offscreen canvas; dynamic crowd geometry reduced at distance. No measured Android FPS claim.
- Route network, six stations, wagon upgrades, economy, passenger counts and save schema/key unchanged.

## Verification
- Previous regression script rerun in Chromium Canvas portrait 393x800 and landscape 832x384: 25 legs, 244 delivered, 4686 coins, 3 wagons, 6 unlocked stations, 3 completed missions, 8 distinct edges, max occupancy 30. Save reload through storage shim; all platform minimum sampled rail-center distances 2.9 units. Deterministic simulation, not a physical phone playthrough.
- Final targeted run after minor visual-only shared vertex fix: real two-finger touch pinch (1.833 zoom), close/far camera, overview reset, pause, compact riding panel, release menu/version smoke. Both orientations passed, no JS errors. Final rendered screenshots inspected. An initial pinch attempt touched overlaid UI; rerun on actual canvas passed.
- Reused original APK wrapper/DEX and adjusted version only. Original package az.demo.railways and signing certificate SHA-256 a6b80f575ce00413edfe592949137d0cb61870d2fc2242d317605943076ba73e, versionCode 2 / versionName 1.0.1. Independent APK v2 signature/digest, ZIP CRC, DEX checksum, exact embedded source and byte-identical ZIP fallback checked. APK SHA-256 d14da6a5a247f14a5fb00d26269177d433dad332795c43d31639dcc61ebeab09; Git blob 99066822c3142c3ae994d7858332df59728109c8; HTML 55df7a8ade86bede3d7c614e74939cef1e2fc6d2.

## Limits
- No real Android installation/update, native save, GPU/WebGL performance or normal Android SDK build tested. Software Canvas render verified; WebGL path retained but not retested this turn. Camera auto framing is approximate, not guaranteed for every screen/angle. Additional scenery checks are clearance based, not comprehensive continuous collision certification.
- The game remains an initial prototype with one train and aggregated passengers. Real boarding animation, new districts and more complex rail operations deferred. Owner phone acceptance required before expanding. Do not claim production readiness.
