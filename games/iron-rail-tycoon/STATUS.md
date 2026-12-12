# Project checkpoint

- Current version: v1.3 Regional Express (development prototype), 2026-12-12.
- Main source: app/src/main/assets/index.html. Earlier sources: versions/v1.0 through v1.2/index.html.
- Android app ID az.demo.hybrid3d; minSdk 24; targetSdk 32; compileSdk 35; versionCode 4; versionName 1.3.
- v1.3 widens the playable plateau and adds Rechnoi and Lesnoi residential districts, two new stations, a four-stop fixed passenger loop, origin-aware commuters, reserved capacity and a route panel. Total population 132 (72+30+30). The existing track is reused; no independent second passenger train yet. Cab/chase/map modes and freight economy retained.
- All four original development-signed APKs are archived under builds/v1.0 through builds/v1.3, with verified Git blob hashes and SHA-256 checksums. Keep signing identity external and deliver the actual new APK directly in the chat after each update.
- QA: software Chromium portrait/landscape, manual four-stop trip, braking, boarding, all three towns served, conservation and capacity, 4h virtual offline progression, save/restore and v1.2 migration. APK CRC, DEX checksum, signature and previous certificate verified. Device installation, hardware WebGL and native WebView persistence remain untested; no SDK Gradle rebuild performed.
- Next milestone: v1.4 drivable trucks and cargo deliveries tied to production. Read ROADMAP.md, CHANGELOG.md and docs/QA-v1.3.md before editing.
