# Traffic Police Simulator 0.22.0 | Android driving stability candidate — batch 22-A

Base: traffic-police-v0.21.0 / 066c6adab1ab4ba65ef11e4cc24efbc4c8306fc1 (verified Android Test code 39).
Candidate: Android Test code 40, unchanged package az.demo.trafficpolice.test and test signing fixture. Godot 4.4.1. No production release.

## Owner feedback and priority
2026-12-16: owner confirmed freezes or stutters specifically while driving v0.21.0. Cause has not been reproduced on physical hardware. Expansion was approved in principle but deferred under the stability gate; 22-A focuses on manual and assisted driving, does not change map geometry, collision rules, simulation or save format except for an optional graphics setting.

## Batch 22-A
- Android starts at session-only Low / 30 FPS (preferred graphics preserved; selecting quality manually releases the cap). Lower requested 3D scale on Low: 0.65 rather than 0.75. Renderer/device support and physical benefit require acceptance.
- Driving settings include a rear-view switch. Android defaults to off for existing and new profiles without a saved choice; users can re-enable it. When enabled, reduce mirror render size, distance and refresh frequency. Off, paused and non-cockpit states do not submit mirror frames.
- Cache immutable lane adjacency and use a parent-based FIFO route search with the same path and tie ordering. Keep 25 intersections, 96 directed lanes, 48 cars and 34 pedestrians.
- No change to control modes, pedals, siren, collision checks, traffic behavior, career/profile and custody functions.
- Add exhaustive route equivalence plus rear-view settings, native driving and full-population 120-second headless soak. The existing QA remains mandatory.

## Next checkpoint
1. Run native import, all previous smoke/route/transport/profile tests, new driving stability smoke, and Android signing/export/integrity/publication gates. See docs/DRIVING_STABILITY_022_QA.md. Device acceptance is independent of headless CI.
2. Owner: install Test APK over 0.21.0; keep existing progress. Test 15+ minutes driving on default Low, mirror off, then mirror on, optionally Medium/High; switch views, use siren and autopilot, report whether freezes recur and circumstances.
3. Only after device stability acceptance proceed to 22-B: 7×5 grid (35 junctions, 140 directed lanes), two outer districts, consistent minimap and lights, bounded static sectors. Keep NPC caps at 48/34, compare performance and run full regression again. Do not release expanded city until proven safe on device.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 49816719328 from 47a890133535b0873942e4ac30ddff76fae72cfb. Artifacts: builds/v0.22.0. Physical Android acceptance remains open.
