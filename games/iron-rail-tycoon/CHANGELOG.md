# Changelog

## Architecture review (2026-12-13)
- Owner rejected v2.0.1 playability. Static review identifies systemic geometry, simulation, input and scale issues. Recorded proposed foundation refactor and acceptance gates; no gameplay or APK change.

## v2.0.1 — Stability & Traffic Fix (2026-12-13)
- Replaced bus routes with dedicated rounded road loops and eight physical stop platforms/shelters. Repaired main road topology, removed unsafe shortcuts, added static ground-solid collision registry and sampled truck hull checks.
- Added stopped-only D/R gear selector, separate brake, reverse camera and lane-constrained bus reverse, including backing from a dock without repeat service. Improved joystick/camera/UI.
- Added protected western compound rail-road crossing and approximate road traffic clearance; preserved previous shared passenger rail block and all 392 inhabitants. Old bus and truck pose migration retains accounting and resources.
- Browser geometry, reverse, walking, targeted crossing, migration and four-hour economy/transport simulation verified. Signed APK reuses v2.0 certificate and package, versionCode 12. Physical Android acceptance and remaining full traffic/control regression pending. v2.1 still blocked.

## v2.0 — Open World (2026-12-13)
- Added saved world clock, automatic day/night color presentation, fixed day/night selection, three internal render resolutions, transport and district shortcuts, larger menu buttons and control help.
- Added text save export/import with confirmation and basic validation. Preserved v1.9 shared-block, bus/rail transfer and other gameplay.
- Recovered original v1.9 source and APK after interrupted commit. v2.0 built as separate package az.demo.ironrail (versionCode 11) with new development certificate because earlier signing key unavailable. No automatic old Android save transfer; do not uninstall v1.x.
- Browser and 4-hour simulation tests passed; signed APK integrity verified. Device testing and full city/traffic expansion pending.

## v1.9 — Connected World (2026-12-13)
- Joined city/regional railway at common hub, extended city loop by 22.6%, one protected block with conflicting departure waits and saved reservation. Bus-to-rail transfers for up to 12 existing East bus residents, dispatcher and autopilot-all. Original v1.9 APK archived now.

## v1.8 — Transit & Mobility (2026-12-13)
- Fixed pedestrian simulation being skipped during automatic truck deliveries; independent updates continue for both. Added safe vehicle exit search, invalid-position recovery and touch/input reset.
- Made lower upgrades sheet collapsible, increased walking joystick, centralized transport/city/interchange/map/status controls in a management menu with larger targets.
- Added two road-graph bus lines with 24 seats each, 80 additional commuters (392 residents total), conserved work/home trips, fares, visible vehicles and stops, automatic operation and manual accelerator/stop/door controls with assisted steering. Added current transport status panel.
- Browser regression tests passed for walking after train/bus exits, auto truck coexistence, bus manual and automatic routes, legacy save and four-hour offline accounting. APK versionCode 9; previous signer and v2 signature verified. Railway graph connections and shared-track protection deferred; device QA pending.

## v1.7 — City Connections (2026-12-13)
- Expanded terrain from 82 x 52 to 142 x 88 (~2.93x area); new peripheral neighborhoods, connected road graph, service access streets and district camera selector.
- Replaced touch arrows with analog joystick and run toggle for walking, steering joystick and separate gas/reverse pedals for truck. Added route guidance along connected roads and improved third-person camera clearance.
- Added fixed hospital, police and fire station construction plots with purchase cost and productivity benefits, police posts and traffic lights with phased stop/go behavior at two road junctions. Service and city traffic models are simplified.
- Added 120 origin-aware transfer passengers (312 total) with regional train, foot connection, city train, work and return stages, separate reserved seats, added coaches and queue/crowd visualization. Passenger transfers operate between separate physical rail circuits.
- Browser logic tests passed, including four-hour offline conservation, civic purchases, guided truck route and red-light wait, and 18 t delivery. APK versionCode 8, prior certificate, verified v2 signature. Device QA pending. Mining equipment deferred.

## v1.6 — Road & Walk (2026-12-13)
- Added a persistent six-wheel truck, paved central road, eastern-terminal branch, marked loading and unloading pads. Manual steering, forward and reverse, braking on release, 18 t capacity and cargo mesh. Transfers subtract from mine stock and add to factory stock; $2/t delivery reward.
- Added walking in the existing world, touch directional controls, first/third-person camera modes and swipe free-look. Enter nearby stationary vehicles; leave stopped truck or docked train. Direct vehicle selection remains available via Transport and Fleet menus.
- Added fixed automatic central ore-delivery route, including offline simulation. Preserved passenger and railway simulation, v1.5 saves and operational scoring. Camera occlusion and traffic/collision fidelity remain limited.
- Browser road, rail and operations QA passed; APK versionCode 7, prior certificate and signature verified. Device testing pending.

## v1.5 — Rail Operations (2026-12-13)
- Added procedural 3D cab pillars, windows, side walls, dashboard and levers in the driving view; preserved swipe, recenter and station/platform cameras.
- Added fixed station signals and 35/20 km/h approach boards, line-specific cruise limits, automatic braking with lookahead, saved manual leg and overspeed statistics, $25 bonus per clean completed manual leg.
- Added synthesized horn and boarding chime with sound toggle, restored offline freight movement even when manual throttle is zero. Preserved all three trains, branches, seven passenger stations and 192 residents.
- Software-browser regression and operational scoring tests passed. Android versionCode 6. Original development signer, APK verified and archived; real-device QA pending. No shared-line interlocking or full timetable yet.

## v1.4 — Rail Network (2026-12-12)
- Expanded the playable plateau approximately 3.3x; added lake, hills, eastern station and two residential districts. 192 inhabitants and seven passenger stations.
- Added a third selectable train, regional branch choice, automatic alternating routes, shared industrial workforce and preserved legacy commuter accounting. Fleet dispatcher switches manual control and automates other trains.
- Added cab swipe free-look and recenter, station platform camera, representative passenger boarding/alighting and animated doors, camera-relative fog, map panning and extended zoom.
- Software browser tests passed, APK signed and verified with prior signer (versionCode 5); device testing pending. Owner-prioritized rail update replaces originally planned truck milestone; truck mode is deferred, not removed.

## v1.3 — Regional Express (2026-12-12)
- Added Rechnoi and Lesnoi residential districts, eight new houses, two side platforms, widened plateau and four-stop circular express service.
- Added 60 residents (132 total), per-district passenger origins, homebound trips, reserved seats to prevent distant district starvation and dispatcher route panel. Preserved money, upgrades, freight and v1.2 saves.
- Software-browser QA, four-stop manual driving and four-hour offline simulation passed. Android versionCode 4; APK signature/identity verified. Device testing pending.
- Archived original APKs v1.0–v1.3 in GitHub with verified binary Git blob identities and checksums.

## v1.2 — Train Drive (2026-12-12)
- Added perspective cab and external chase cameras, integrated speed, destination, distance, traction, braking and door HUD.
- Added distant procedural mountain/forest scenery in driving views; preserved overhead map and simulation. Enlarged driving viewport. Canvas perspective near-plane clipping and base-layer rendering.
- Preserved v1.1 save key and passenger economy; incremented Android versionCode to 3. Development APK built, software browser QA and signature verified. Device and GPU tests pending.

## v1.1 — Passenger Edition (2026-12-12)
- Separate freight and passenger rail loops, residential district, two stations, 72 commuting residents, fares and work-dependent productivity.
- Manual passenger traction, braking, boarding, autopilot, v1.0 save compatibility. Development APK versionCode 2. See docs/QA-v1.1.md.

## v1.0 — Hybrid Tycoon (2026-12-12)
- Procedural stylized 3D world, mining, freight train, factory, upgrades, contracts, orbit/zoom/follow camera and local/offline progress. Initial development APK, versionCode 1.
