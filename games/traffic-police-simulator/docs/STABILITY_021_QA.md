# 0.21.0 stability QA
Base v0.20.0 (43ac3607), Android Test code 38 → 39. Runtime Godot 4.4.1 for Android. Local source checks use Godot 4.8. They do not measure the owner's Android GPU, thermal throttling or real touch latency.

## Local source checks
- Headless import: no parse/script load errors.
- New stability smoke: 1680 indexed vehicle-footprint comparisons with brute force, persistent slow-window fallback 2→1→0, no downgrade from a single hitch, manual reset, pause/resume releases touches and disables rear camera, tablet reopening, population unchanged (48/34).
- Driving HUD: 144 layouts, safe area, three steering modes and simultaneous input.
- City flow: 952 pedestrian footprint comparisons, two-person crossing reservation, signal countdown, live lane index.
- Full integrated regression: PATROL_SMOKE_OK, 850785 assertions; no script errors.
- Two transport crews: all three cases delivered, 12 hinges, preserved reload, no repeated bonus at both 20/60 Hz.
- Station route: all four routes at both 20 Hz and 60 Hz, siren on/off, manual takeover, no overlap or collision, station intake.
- Isolated v0.20.0 profile written by the original source then read by candidate: score, checks, fines, career funds, steering, sensitivity, pedal size, side inset, opacity, fuel, preferred quality. Runtime fallback does not overwrite saved quality.

## Reproduction
```sh
godot --headless --editor --import
godot --headless -- --smoke
godot --headless --script res://tools/stability_smoke.gd -- --traffic-qa
godot --headless --script res://tools/driving_hud_smoke.gd -- --traffic-qa
godot --headless --script res://tools/city_flow_smoke.gd -- --traffic-qa
godot --headless --script res://tools/traffic_route_smoke.gd -- --traffic-qa --physics-60
godot --headless --script res://tools/crew_transport_smoke.gd -- --traffic-qa --physics-60
```
Repeat route/crew without `--physics-60` for 20 Hz. Require each completion marker, no script/parse/assertion errors. For profile compatibility, run profile_compat_smoke.gd with old source and `--write-legacy`, then with new source and no write flag, both using an isolated XDG_DATA_HOME and TRAFFIC_QA_PROFILE=isolated. Never run against a player's real profile.

## Device acceptance (not yet performed)
- Install over the same test channel v0.20.0, code 38. Verify old profile and control settings.
- Drive 15 minutes on Medium and High, in rain and at night; switch first/third person and rear view, use all three steering modes and pedals, test background/resume.
- Inspect long shifts, busy intersections, siren, route completion, manual takeover, custody and two transport crews.
- Record FPS and any frame hitch/freeze; report phone model, Android version, graphics level, camera view, weather and elapsed gameplay time. No claim of freeze-free behavior without physical acceptance.

## Local CPU benchmark (Godot 4.8 headless)
Three runs per source version, same host, same 48/34 population and 60 Hz simulation, 300 warm-up + 2400 samples per run. Median of runs; times are milliseconds per `advance_traffic` call (not FPS):
| Metric | v0.20.0 | v0.21.0 |
|---|---:|---:|
| Mean | 1.196 | 1.093 |
| Median | 1.074 | 1.014 |
| p95 | 1.565 | 1.435 |
| p99 | 2.737 | 2.329 |
All six runs completed exactly 77 route transitions and 19 pedestrian crossings. The median mean was 8.6% lower; results exclude rendering and cannot predict Android frame rate or prove elimination of freezes. One baseline run had two >16.667 ms calls and one candidate run had one; the other runs had none.
