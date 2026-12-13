# Traffic Police Simulator — native Godot

v0.3.0 Visual Upgrade candidate. Godot 4.4.1 / GDScript / Compatibility renderer, original procedural 3D assets. Native Android APK and ZIP are published by CI only after verification. Previous [v0.2.0 APK](builds/v0.2.0/Traffic_Police_Simulator_v0.2.0.apk) is preserved.

## Controls
Left analog joystick, drag to orbit camera, two look fingers to zoom, first/third person, recenter, sprint, sensitivity, quality presets, minimap. Desktop WASD, Q/E, Shift, mouse drag/wheel. Select a vehicle, stop, approach shoulder, inspect and decide.

## Visual upgrade
Three different generated car silhouettes with bevelled 3D hulls, glass, painted roofs, wheels, trim and plate text. Original textured pavement, masonry and grass; street furniture, storefronts, sky/light; detailed articulated officer. Stationary box geometry grouped into MultiMesh renderers by material and 40 m cell. Native preview mode captures actual rendered game frames if CI renderer is available.

## Limitations
Stylized procedural art, not photorealistic. No driving or complete traffic graph yet. Headless tests are not device touch or visual performance acceptance. Debug signer is temporary until persistent secrets configured; reinstall may remove saves. See STATUS.md.
