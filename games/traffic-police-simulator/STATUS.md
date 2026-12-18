# Traffic Police Simulator v0.24.5 - radio and driving stabilization

Active branch: `traffic-police-v0.24.5`. Source base: published v0.24.4 `f8d40e9e9244f9c596a49673b7ac3f51d36ff91d`. Android test versionCode 48; signing/package identifiers retained.

## Delivered in source
- Preserve patrol vehicle driving and lights while the radio panel is open: previous code advanced only civilian traffic and effectively froze player driving.
- Provide dedicated floating close-radio control outside scrollable modal; clear touches when closing. Show radio access regardless of shift state while gating commands according to active shift/rank, and explain restrictions.
- Use bounded radio panel and dynamically reposition close button at layout refresh; keep scaled touch event path.
- Retain centre-junction marker and junction occupancy/pedestrian gates without modifying vehicle paths.
- Extend existing native smoke around radio close and moving-car access.

## Acceptance
Run Godot 4.4.1 native smoke, visual preview, Android signed Test APK export, signature, package/version, ZIP equality and verified publication. Real phone FPS, touch and long-drive endurance remain open and must not be represented as completed. Main is at 0.18.5 and is intentionally not overwritten.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50237161845 from 7428c9690564d944c30027dfe19265d792ca475b. Artifacts: builds/v0.24.5. Physical Android acceptance remains open.
