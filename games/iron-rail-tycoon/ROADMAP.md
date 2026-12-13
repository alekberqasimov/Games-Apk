# Roadmap and corrective release gate

Mobile-first, stylized low-poly 3D industrial valley, one continuous world, shared economy and save. The player may automate or operate trains and eventually other vehicles. Rail gameplay takes precedence following the owner's v1.4 request.

| Version | Scope | State |
| --- | --- | --- |
| 1.0 | Mine, freight train, factory, contracts, procedural 3D | Imported |
| 1.1 | Residential district, separate passenger loop, stations, commuting workers, manual express driving | Imported |
| 1.2 | Cab and chase cameras, throttle/brake, station approach | Implemented; device QA pending |
| 1.3 | Additional towns/stations, origin-aware commuters | Implemented; device QA pending |
| 1.4 | Expanded terrain, two regional branches, three selectable trains, free-look and platform camera | Implemented; device QA pending |
| 1.5 | Procedural cab detail, fixed station signals, speed zones, manual service scoring, synthesized horn/chime | Implemented; device QA pending |
| 1.6 | Drivable truck, connected ore delivery, pedestrian movement and stationary vehicle entry/exit | Implemented; device QA pending |
| 1.7 | 2.93x map area, connected streets, joystick/pedals, civic services, traffic signals and passenger interchanges | Implemented; device QA pending |
| 1.8 | Vehicle-exit and walking fix, compact management UI, two bus routes and live transport panel | Implemented; device QA pending |
| 1.9 | Shared passenger track block, longer city rail loop, bus-to-rail transfers | Implemented; device QA pending |
| 2.0 | Integration release, day/night presentation, graphics settings, shortcuts, save export/import | Prototype built; owner reported movement/traffic defects |
| 2.0.1 | Stability & Traffic Fix: road/rail separation, collision geometry, bus stops, controls, camera, save migration and QA | Corrective build available; owner rejected playability |
| 2.0.2 | Proposed foundation refactor: unified spatial model, movement and controls, coherent test district | Architecture review; implementation pending |
| 2.1 | Mobile optimization and playability | Blocked until corrective acceptance |

## v1.5 proposed acceptance targets
- Preserve v1.4 branch selection, three selectable trains, cab free-look, platform view, population conservation and save compatibility.
- Improve railway environment and cab visuals; add meaningful approach and signalling mechanics appropriate to the route model, with clearly documented limitations.
- Test portrait and landscape, old saves, offline progression and software/hardware render paths when available.
- Produce the actual versioned APK in the chat, archive it on GitHub, update QA and checkpoints.

Scope is provisional. There is no shared-line multi-train interlocking system or realistic rail physics yet. Actual Android device verification remains pending. Do not call planned features implemented.

## v1.6 proposed acceptance targets
- Preserve all previous rail controls, camera modes, branching, passenger conservation, station rules, manual service log and saved economy.
- Integrate a drivable truck with actual loading/delivery into the existing economy, plus walking and vehicle entry/exit where feasible. Avoid disconnected minigames.
- Verify save migration, controls, portrait/landscape, and offline economy; deliver the actual signed APK in chat and GitHub. Bridges, tunnels, timetable, engine/wheel audio and deeper rail scenery remain future work, not completed v1.5 features.

## v1.7 owner-prioritized release
Implemented a larger area, connected roads, touch joystick and pedals, route guidance, civic construction at fixed plots, two controlled road junctions and actual transfers between separate passenger lines. The original mining machinery milestone was deferred at the owner's request.

## v1.8 owner-prioritized release
Fixed walking after vehicle exit and during automatic trucking, introduced a compact lower panel and unified management menu, and added two working bus lines with conserved passengers and direct industrial trips. The previous railway graph target is deferred, not completed. Live vehicle status is not a fixed timetable.

## v1.9 proposed acceptance targets
- Preserve mobile walking/exit fix, management navigation, buses, truck, civic services, three existing trains, all 392 residents and saved progress.
- Extend railway distances and establish physical connections. Implement and test route reservations and block protection before allowing multiple trains on the same track; include collision and deadlock regressions.
- Improve bus-to-rail transfers and passenger destinations with conserved counts, actual routing and timetable where verified.
- Improve usability and device performance; verify Android installation, GPU path and native storage if hardware is available.
- Retain later goals: mining equipment, free construction, emergency dispatch, lighting, day/night and sound. Do not compress unfinished work into an unsupported v2.0 completion claim.
- Deliver signed APK and ZIP fallback in chat, archive the exact APK/source and QA in GitHub.

## Mandatory v2.0.1 corrective milestone
Read [PLAN-v2.0.1](docs/PLAN-v2.0.1.md) and [QA-v2.0.1](docs/QA-v2.0.1.md). Built the corrective release with dedicated rounded bus roads/stops, D/R for buses and truck, obstacle checks, repaired road shortcuts, western crossing protection and save migration. Browser tests and signed APK verified. Owner Android acceptance, full geometry/traffic/control regressions and remaining P0/P1 fixes are still required; use v2.0.x if further corrective releases are needed. Freeze new features and v2.1.

## After v2.0.1
v2.1: device optimization and playability. Later: wider rail network, more traffic and services, emergency dispatch, arbitrary construction, mining machinery, actual lighting and schedule simulation. Preserve all functioning modes and deliver actual APK plus ZIP in chat. v2.0 uses a separate package from v1.x; verify signer before an update.

## Owner rejection and architecture review
[ARCHITECTURE-REVIEW-v2.0.1](docs/ARCHITECTURE-REVIEW-v2.0.1.md) supersedes the additive corrective strategy. The existing APK remains v2.0.1, not accepted. Implement a coherent shared-world vertical slice rather than new isolated routes or bigger UI overlays. Exact map scale and engine migration remain proposals; preserve current saves and APKs. Actual mobile playability is the release gate.
