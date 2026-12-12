# Project checkpoint

- Current version: v1.5 Rail Operations (development prototype).
- Main source: app/src/main/assets/index.html; prior sources archived in versions/v1.0 through v1.4.
- Android ID az.demo.hybrid3d; minSdk 24; targetSdk 32; compileSdk 35; versionCode 6, versionName 1.5.
- v1.5 preserves three independently selectable trains, five districts, 192 residents, seven passenger stations, the larger map and branch selection. New: view-only procedural 3D cab geometry, fixed station signals and 35/20 speed signs, cruise/approach limits, automatic approach braking, saved manual leg/overspeed log, $25 reward for clean manual legs, synthesized horn and boarding chime, and automatic freight progress when offline even if manual throttle was zero.
- APK archive: builds/v1.0 through v1.5. Latest APK and source Git blobs verified against local originals. Keep signing identity private; provide the actual versioned APK directly in chat after each update.
- QA: software Chromium, portrait and landscape, four virtual hours and 192-person conservation, all three trains and branches, free-look/platform cameras, save migration, release HTML smoke test; clean/overspeed manual scoring and 1,200 seconds of automatic speed-limit checks passed. APK CRC, DEX checksums, v2 digest/RSA signature, original certificate and embedded source verified. Physical Android installation, native storage, actual audio, GPU performance and standard SDK/Gradle rebuild untested.
- Signals are station/approach indicators, not interlocking; passenger braking still assisted and freight physics simplified. Cab geometry is visible only in its camera. No bridges, tunnels, full timetable, engine/wheel sounds or truck/free-walk modes yet.
- Next proposed milestone: v1.6 drivable trucks and walking/vehicle entry (see ROADMAP.md). Read latest QA, status and changelog before editing. Owner's rail gameplay preferences remain binding.
