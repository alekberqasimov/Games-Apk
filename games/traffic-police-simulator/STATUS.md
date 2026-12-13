# Checkpoint
- v0.1.0 First Patrol: signed native Godot APK published. Commit 5f6b09932542dd45b85107636535b495e3ff38cc, CI passed. Device acceptance pending.
- v0.2.0 Controls & Camera: signed APK and ZIP published, CI success (run 49149413321), commit 85239dcd9d9dc98fb6110f5cfedbc8f3752e5fe7. Analog joystick, multitouch orbit/pinch, sprint, minimap, adaptive HUD and quality presets. Device acceptance pending.
- v0.3.0 Visual Upgrade candidate: original beveled sedan/SUV/hatchback hull meshes, separate glass/roof/trim/wheels/plates, detailed procedural officer with limb movement, texture tiles, masonry fronts and storefronts, street furniture, sky and daylight, cell-based static box batching. Corrected continuous sidewalks crossing the road. Previous patrol simulation and controls retained.
- CI: native headless visual resource, traffic, controls tests; optional real renderer captures; Android signed export/CRC/ABI/ZIP verification and publication. Results pending. Do not claim APK or screenshots until verified.
- Same package az.demo.trafficpolice. Temporary debug certificate is regenerated each CI run unless persistent signing secrets are configured. May require uninstall (local progress loss). No keys committed.
- Art remains procedural stylized 3D; no photorealism or physical device FPS measured. Next v0.4.0 driveable patrol car after acceptance.
