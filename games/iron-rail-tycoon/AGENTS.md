# IRON & RAIL development protocol

## Current checkpoint
Read STATUS.md, ROADMAP.md, CHANGELOG.md and the latest QA report before changing the project. Current baseline: v2.0.1 Stability & Traffic Fix (corrective APK built; owner rejected playability). Read docs/ARCHITECTURE-REVIEW-v2.0.1.md first. Do not add more isolated bus loops or version-layer function wrappers. Proposed v2.0.2 foundation refactor uses one world geometry and shared movement authority; preserve existing APKs and saves. Read docs/PLAN-v2.0.1.md and docs/QA-v2.0.1.md before editing. Next mandatory target: owner Android acceptance and any further v2.0.x corrections. Preserve functional stops and D/R controls while integrating bus routes into a common street network; do not preserve isolation as a design requirement. Freeze new features and v2.1 until spatial, control and traffic acceptance gates pass and owner Android acceptance is obtained. Do not reuse graph-connectivity or population tests as evidence of collision safety. v1.9 recovered and archived. v2.0 uses a separate package az.demo.ironrail because original key was unavailable; do not instruct users to delete v1.x or claim compatible in-place update. Verify signing availability for every build. Owner specifically requires reliable walking after exit, easier bottom navigation and buses; preserve these fixes and the unified management menu. Owner prioritizes spacious terrain, intuitive joystick/pedal controls, connected roads, buildable civic services and commuter transfers; do not revert these improvements. Preserve the walking and truck controls, real ore delivery and existing railway features. The owner's railway expansion takes precedence over the previous truck milestone. Preserve the three trains, route choice, free-look and platform view.

## Product principles
- One continuous stylized low-poly 3D world and a shared economy/save, not disconnected minigames.
- Real interactive transport and visible passengers with economic consequences.
- Preserve Russian UI, offline operation and mobile touch controls unless the owner explicitly approves changes.
- Preserve the current applicationId and compatible save schema. A signing-key failure must be explicitly disclosed. The v1.x to v2.0 package change is documented as a one-time standalone preview. Do not reset or discard progress silently.
- Retain hardware WebGL plus software fallback until a tested replacement is adopted.

## Release workflow
1. Inspect the current code and checkpoint; implement the next agreed version.
2. Verify economy, passenger conservation, camera, touch/drive controls, save migration and offline simulation. Test portrait and landscape; document what cannot be tested.
3. Update versionCode/versionName, CHANGELOG.md, STATUS.md and QA notes. Keep screenshots of actual working gameplay.
4. Build with a supported Android SDK where available. Verify APK identity/signature and never claim real-device testing without evidence. An update requires the original signing identity; never commit or publish signing keys.
5. Commit the version and create a tag when verified. Keep earlier APKs and source history intact. Do not call a prototype production-ready.

The instruction "continue" means proceed from the current documented checkpoint, not skip versions or just write another plan. If the build cannot be completed, report the blocker and preserve partial work.
