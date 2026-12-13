# QA v2.0 Open World

Date: 2026-12-13. Baseline v1.9 source 1cafa21c8087650a025c91c8e992070660293340; release source 211fcb6c9669d49e7d8f1e9a0c9bf7afc1209e90.

## Verified in current turn
- Chromium Canvas fallback with 393x800 portrait and 832x384 landscape. File navigation blocked by browser policy; loaded actual source using set_content and an in-memory localStorage shim. Animation callback suppressed for deterministic testing, manually rendered frames. Day/night screenshots, UI time controls, eco/auto quality selection, export code and unified menu clicked. No uncaught JS errors in test paths. Saved state JSON confirmed after simulation. Release smoke passed with diagnostics removed.
- Four virtual hours, 57,600 x 0.25 s steps: calendar day 21, 230 city and 231 regional completed shared-block passages, 694 East bus-to-rail work arrivals and 685 home returns. Counts are cumulative. Sample final state commuter cohorts total 392 (132 municipal + 60 regional + 120 transfer + 80 bus). This is an automatic-operation regression, not new per-step collision testing.
- APK binary manifest versionCode 11/versionName 2.0 and new package/class, unchanged minSdk 24, ZIP CRC, DEX SHA-1 and Adler32, exact embedded release HTML, independently parsed APK v2 RSA signature and content digest verified. SHA-256 37c1b668b7b5b24f0648ac327d09f40b052956ab394b569b0b94be6fa52d0262; Git blob cd90761c67e6f29a554e8397b4c666e4717d9c4e; certificate fingerprint b861085b4d0a3b82092996de02e4733f27b2cd3c48f66c8711221e9e1227ac08. ZIP fallback byte-identical. APK uses reused wrapper, not an Android SDK build.

## Limitations
- Original signing key unavailable; separately signed package az.demo.ironrail avoids overwriting old app. Old installation and its data remain independent. v1.x APK cannot automatically export native save; v2.0 supports text export and import of compatible JSON. Import/reload on actual device not verified. No private key in repository.
- Day/night is a global scene color filter, not physically simulated sun, headlights or streetlights. Time is presentation only; existing shift simulation unchanged. Graphics modes change pixel ratio, not a measured frame-rate gain.
- Physical Android installation/update, native storage, WebGL, actual audio, frame rate, conventional Gradle build and new manual transport regression not tested this turn. Existing v1.9 world and transport limits persist. Emergency dispatch, arbitrary construction, broader map, general rail interlocking, full timetables and mining machinery remain backlog.
