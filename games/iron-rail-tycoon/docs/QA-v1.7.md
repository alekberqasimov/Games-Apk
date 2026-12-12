# QA v1.7 City Connections

Date: 2026-12-13. Prior source blob 63010eee4f51e5195525405e6ca3c5745df16ad0; release source f43485caa357cbc897a6a3d32551f89d87f8cd91.

## Verified
- Chromium Canvas renderer, portrait 393x800 and landscape 832x384. Service build controls, funds deduction ($2700 for 3 services + light + police post), district navigation and route panel; road graph reachable from mine to every destination, guided truck to hospital, red-light stop/resume, gas pedal pointer action and 18 t ore delivery, analog walking joystick pointer input.
- Ten virtual minutes: 168 work deliveries and 95 home returns by the new transfer cohort in test run. Four-hour offline regression: 4,715 work deliveries, 4,640 returns and 4,731 transfer boardings in one test run (cumulative, not unique residents). All original 192 residents and new 120 preserved; per-cohort capacity checked. v1.6 save migrated with cash and mine upgrades preserved. Saved state reload tested with localStorage shim.
- Two full browser city test runs passed; final cosmetic/count-label adjustments followed second run, JS syntax and final APK payload verified. Native performance still unknown.
- APK ZIP CRC, DEX SHA-1/Adler32, v2 digest/RSA signature, previous certificate and package/activity identity, embedded final HTML, versionCode 8/versionName 1.7. SHA-256 dcbe8eeb9f010acc551a8d11bc28a46aeb3a7ebe0daa630857ae7a3f07d256c0; Git blob 680c75242c8a1ed4faa80158fb95bc96316bf15c. Signing key excluded.

## Limitations
- Physical Android installation/update, native WebView storage, GPU path, real-device frame rate, audio and conventional Android SDK build not tested.
- New road network covers expanded terrain; the old rail loops and industrial yard retain their prior distances. Interchanges are actual conserved passenger queues and simplified walking transit, not trains sharing a connected track graph. Existing rail signalling is not collision protection. Longer rail routes, shared-track blocks and timetables remain next work.
- Road guidance follows graph edges with simplified turning and stop/go; cars do not have a full collision/traffic-lane model. Officers and lights are placed at two predefined intersections. Civic construction is limited to fixed plots with productivity modifiers; emergency services do not simulate disease, crime or fires. Some crowds are representative low-poly models; camera occlusion can still occur. Economy and controls need real-device balancing.
