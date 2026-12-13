# Traffic Police Simulator — native Godot

v0.2.0 Controls & Camera source candidate. Android APK and ZIP are published by CI only after validation. Previous [v0.1.0 APK](builds/v0.1.0/Traffic_Police_Simulator_v0.1.0.apk) and [ZIP](builds/v0.1.0/Traffic_Police_Simulator_v0.1.0.zip) remain available.

## Controls
- Left joystick: analog walking, any direction. Right/unoccupied screen drag: orbit camera and vertical look.
- Two look fingers: pinch camera distance; joystick finger excluded from pinch.
- View toggle, recenter, sensitivity cycle, sprint toggle, Low/Med/High quality and FPS caps (30/45/60, targets not measured).
- Minimap shows traffic, player heading, selected vehicle. Select car, stop, approach bay, inspect, choose fine/release.
- Desktop: WASD, Q/E, Shift, mouse drag and wheel. Procedural character limb animation, not skeletal assets.

## Build and limitations
Godot 4.4.1, GL Compatibility, GDScript. Native Android export via GitHub Actions. Fictional rules. No drivable car, complex collision physics, turning traffic or photoreal graphics yet. Headless tests are not device touch or visual acceptance. Prior debug certificate was temporary; new test builds may require uninstall, losing local data. Configure persistent signing before distributing updates. See STATUS.md.
