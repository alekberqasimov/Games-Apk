# Driving stability 0.22.0, 22-A
Owner confirmed v0.21.0 freezes/stutters while driving. Actual Android GPU, thermal limits and frame pacing are not observable from headless CI. The following are risk mitigations, not a diagnosed root cause or a freeze-free guarantee.

## Acceptance gates
- Godot 4.4.1 headless import and previous full integrated smoke.
- tools/driving_stability_smoke.gd: all 9216 ordered lane pairs and 96 return cycles compare exact paths against the original FIFO search; adjacency order is unchanged; repeated preparation resets the graph.
- Test conservative session start, 30 FPS target and saved preferred quality, independent rear-view setting and no refresh when disabled, bounded refresh count and viewport size, persisted mirror setting, reset.
- 7200 manual-drive steps at 60 Hz (120 simulated seconds), real 48/34 population, periodic controlled free-lane test relocation, manual controls, camera, cockpit, HUD, lights and siren. Require finite poses, population invariant and movement. Headless measures simulation, not actual frame rate or touch latency.
- Keep 144 safe layouts and simultaneous gas/steer/brake input, pause/resume, indexed footprint checks, station routing at 20/60 Hz, profile round trip, all prior cases and crew transports. No weakened old gates.
- Android Test package, monotonically increasing version code 40, same test certificate, CRC, compiled payload, byte-identical ZIP, published blob hash.

## Reproduction
```sh
godot --headless --editor --import
godot --headless -- --smoke
godot --headless --script res://tools/driving_stability_smoke.gd -- --traffic-qa
godot --headless --script res://tools/driving_hud_smoke.gd -- --traffic-qa
godot --headless --script res://tools/stability_smoke.gd -- --traffic-qa
```
Use the existing workflow for the remaining route/transport/profile tests and signed Android Test export.

## Owner device test
Install over 0.21.0, never uninstall unless explicitly backed up. Default 30 FPS / Low with mirror off: drive for 15 min in the normal city, manual gas/brake/three steering modes, pursuit, autopilot, rain/night, first/third person. Enable mirror in Settings and repeat; select Medium/High only after the stable baseline. Check background/resume and progress retention. Record phone model, Android version, elapsed time, driving view, quality, weather, siren/autopilot, mirror state, whether the whole app stops or just car motion. No phone result yet.

## Expansion
22-B is blocked on owner device acceptance. The existing city stays unchanged in 22-A. Proposed 7×5 extension has 35 intersections, 140 directed lanes, eight new blocks. Preserve existing node/lane IDs, 48/34 cap, prebuilt simple geometry; no runtime synchronous district loading. QA to be defined after the gate.
