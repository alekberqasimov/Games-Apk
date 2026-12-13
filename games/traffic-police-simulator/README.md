# Traffic Police Simulator — v0.1.0 First Patrol (source candidate)

Original native Godot 4.4.1 project, GDScript and 3D meshes; no HTML/WebView. First 200 x 200 m procedural district, four straight traffic streams, 20 simulated cars, signal phases, third/first-person officer, touch patrol controls, radar history, document inspection, score and local career profile. Fictional rules and documents, not a guide to Azerbaijani traffic law. No driving, pedestrians, actual crashes, pursuit, advanced skeletal animation or photoreal assets yet.

## Run
Import project.godot in Godot 4.4.1 and press F6/F5 (main scene). Keyboard WASD + Q/E; touchscreen arrow buttons and turn controls. Choose a nearby car, signal to pull over, walk to the shoulder bay, inspect documents, then choose fine or release based on speed or missing documents. Car geometry is procedural placeholder art. Target 30 FPS on lower-end Android, not measured.

## Export
Use matching Godot export templates, Java 17 and Android SDK 34 following official Godot 4.4 Android export docs. Android preset package az.demo.trafficpolice, ABI arm64 and armeabi-v7a, version code 1. Run headless import and smoke test before export. Keep signing keys out of repository. Configure persistent signing before distributing updates.

Status: source authored; runtime, export, and physical Android validation not yet performed. No APK claimed. See STATUS.md.
