# Project checkpoint

- Current version: v1.2 Train Drive (development prototype), 2026-12-12.
- Main source: app/src/main/assets/index.html. Prior releases: versions/v1.0/index.html and versions/v1.1/index.html.
- Android wrapper: app/src/main/java/az/demo/hybrid3d/MainActivity.java. App ID az.demo.hybrid3d; minSdk 24; targetSdk 32; compileSdk 35; versionCode 3.
- v1.2 adds cab and external perspective views of the same world, a cockpit HUD and controls, distant scenery, and a larger driving viewport. The passenger simulation and save key remain unchanged.
- Development APK v1.2 built and integrity/signature verified locally. Binary archive transfer pending; see builds/README.md and SHA256SUMS.txt. Do not infer that a binary has been uploaded. Original signing key must be preserved externally.
- QA: Canvas fallback verified in Chromium with storage shim, portrait and landscape. Hardware WebGL, Android installation/native persistence, actual device performance and standard Gradle rebuild are pending. Cockpit is an overlay, not a modeled interior; assisted stopping and simplified distances retained.
- Next milestone: v1.3 additional towns, stations and commuter routes. Read ROADMAP.md, CHANGELOG.md and docs/QA-v1.2.md first.
