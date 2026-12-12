# IRON & RAIL development protocol

## Current checkpoint
Read STATUS.md, ROADMAP.md, CHANGELOG.md and the latest QA report before changing the project. Current baseline: v1.8 Transit & Mobility. Next proposed target: v1.9 physically connected railway network, longer routes, routing and block protection. Owner specifically requires reliable walking after exit, easier bottom navigation and buses; preserve these fixes and the unified management menu. Owner prioritizes spacious terrain, intuitive joystick/pedal controls, connected roads, buildable civic services and commuter transfers; do not revert these improvements. Preserve the walking and truck controls, real ore delivery and existing railway features. The owner's railway expansion takes precedence over the previous truck milestone. Preserve the three trains, route choice, free-look and platform view.

## Product principles
- One continuous stylized low-poly 3D world and a shared economy/save, not disconnected minigames.
- Real interactive transport and visible passengers with economic consequences.
- Preserve Russian UI, offline operation and mobile touch controls unless the owner explicitly approves changes.
- Preserve applicationId and backward-compatible saves. Do not reset or discard progress silently.
- Retain hardware WebGL plus software fallback until a tested replacement is adopted.

## Release workflow
1. Inspect the current code and checkpoint; implement the next agreed version.
2. Verify economy, passenger conservation, camera, touch/drive controls, save migration and offline simulation. Test portrait and landscape; document what cannot be tested.
3. Update versionCode/versionName, CHANGELOG.md, STATUS.md and QA notes. Keep screenshots of actual working gameplay.
4. Build with a supported Android SDK where available. Verify APK identity/signature and never claim real-device testing without evidence. An update requires the original signing identity; never commit or publish signing keys.
5. Commit the version and create a tag when verified. Keep earlier APKs and source history intact. Do not call a prototype production-ready.

The instruction "continue" means proceed from the current documented checkpoint, not skip versions or just write another plan. If the build cannot be completed, report the blocker and preserve partial work.
