# Traffic Police Simulator 0.21.0 | Android stability candidate

Base: `traffic-police-v0.20.0` / `43ac36079bd23f78a0e74215e776cd18665953cc`.
Android Test code 39, package `az.demo.trafficpolice.test`. Preserve the existing public test signing identity and profile. Production remains separate and unapproved. Godot Android export target 4.4.1.

## Batch 21-A: stable control and rendering
- Exact spatial vehicle queries during the pedestrian pass; keep 48 cars, 34 pedestrians, all collisions, lane and junction guards.
- Android session-only graphics budget: two sustained two-second overload windows can reduce effective graphics one level. It never changes simulation, input, rewards or saved quality. Manual graphics selection resets the budget. Normal app resume discards timing samples.
- Lower visual redraw cadence for the driving console and rain at lower quality; smaller, less frequent rear-view rendering; no rain or mirror removal. Avoid redundant hidden-tablet work, layout and theme writes, and daylight lamp sorting.
- Release touch ownership and suppress simulation/rear viewport during application pause, save once per background transition, resume with a clean timing window. This is not a guarantee against OS or GPU faults.

## Gates
Source candidate: local Godot 4.8 headless import, targeted regression, previous profile round-trip. See docs/STABILITY_021_QA.md. Android signing/export, exact artifact publication and physical device acceptance are separate gates. Use the dedicated branch and the version-aligned GitHub workflow, not main. The workflow must verify signature, package, code, CRC, compiled payload, byte-identical ZIP and published blob identity before delivery.

## Next checkpoint
Complete the Android Test CI gate, verify both exact downloadable artifacts and test v0.20.0 → v0.21.0 in-place on the owner's phone. Check 15+ minutes of driving with rain, lights, rear view, multitouch, siren, station transport and background/resume. Record FPS/hitches and any reproducible freezes. Do not expand the city or add NPCs until stability acceptance; then proceed to 0.22.0 expanded districts.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 49812502385 from 953fece1511653b41ffa8bf4e09b871d20921a1f. Artifacts: builds/v0.21.0. Physical Android acceptance remains open.
