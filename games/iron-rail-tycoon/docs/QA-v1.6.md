# QA v1.6 Road & Walk

Date: 2026-12-13. Previous source blob de017a5bf363caecf9533cb2e1203584aabb47c0; release source 63010eee4f51e5195525405e6ca3c5745df16ad0.

## Verified
- Local Chromium with software Canvas renderer, portrait 393x800 and landscape 832x384. Actual pointer-down/release drove truck from mine to factory; loaded 18 t, unloaded 18 t, recorded $36 delivery bonus. Tested first/third-person switching, pedestrian movement with keyboard and enabled nearby entry action, exit and re-entry of truck, regional train exit at a station and re-entry. Transport HUD and screenshots inspected.
- Automatic central delivery continued during a four-hour virtual offline test (more than 1,400 simplified delivery transactions in test state). Cargo capacity 18 t maintained, all five districts conserved population 192. v1.5 migration without road fields preserved cash and mine upgrades; state reload worked with storage shim. Release HTML smoke test had no diagnostic interface or uncaught errors.
- Re-ran v1.5 regression: three selectable trains, two branches, free-look, platform, braking, migration, four-hour offline progression. Operational regression: clean manual rail leg $25, overspeed no bonus, auto zone deviation zero, horn control, station signals, journal, offline freight.
- APK CRC, DEX SHA-1 and Adler32, package/activity identity, v2 content digest and RSA signature, same certificate, embedded release HTML, manifest versionCode 7/versionName 1.6. SHA-256 a56c583fe11c02c374592cc679f215127fcb15eb51c80bdcb74028fa106a41c3; Git blob 4c918faa835ba71c5d2be77c5ebb8c42b53676ac. ZIP source/package CRC checked locally. No signing key exported.

## Limitations
- Actual Android installation/update, native WebView storage, hardware WebGL performance, audio and standard Gradle/SDK build have not been tested. Original native wrapper reused and signed with previous development key.
- Manual truck confined to simplified road corridors; building/lake collision checks for pedestrians approximate, rail crossings have no traffic interlocking or collision model. Auto delivery is a fixed central route, only enabled from central road; economy balance provisional.
- Third-person camera can be occluded by structures and platform roofs, particularly in software projection; no camera collision avoidance. Truck first-person is an eye-level perspective, not a full dashboard model. Movement and entry are simplified, no character inventory or building interiors. Some passenger figures remain representative groups.
- The planned mining machinery, construction, timetable, audio expansion and broader scenery are not implemented by this release.
