# QA v1.4 Rail Network

Date: 2026-12-12. Prior source v1.3 Git blob ebb25faf212f4df32d9bb03e930939d12717aa13; new source e37a4d7fb2d2ea630f90c6ee3d94fe13151fe37e.

## Passed
- Chromium Canvas fallback at 393x800 and 832x384. Three separately selectable trains; selecting one for manual driving returns the others to automatic mode. Regional train follows selected branch; manual route choice at hub before boarding; automatic service alternates branches.
- Manual traction, braking, cab pointer free-look and recenter, chase/platform modes, animated doors and passenger exchange. Screenshot review identified excessive fog at remote stations; camera-relative fog and platform positioning were corrected.
- Four virtual hours of offline simulation; both new districts served, capacity and population conservation of all five districts (192 total), v1.3 save migration, save/restore.
- APK ZIP CRC, DEX SHA-1 and Adler32, original signing certificate, Android versionCode 5/versionName 1.4, embedded HTML, APK v2 RSA signature and content digest. SHA-256 2e575835e493c011dd2fd22315d15eb75545726e77806b60c50776e4354b4169. Original binary Git blob 478fdcdb3e1f45f814d3dcf76a2b3a3bcb26197c.
- Direct APK delivery in chat and binary archive retained.

## Limitations
- Device installation/update, native WebView storage and hardware WebGL performance not tested. Browser ran software-rendered procedural 3D; no Android SDK/Gradle rebuild executed. Development signer, not a Google Play release.
- Map is a stylized enlarged plateau, not a streamed open world. The new regional line contains two alternative branches with a shared section used by one train; existing city/freight loops remain separate. No simultaneous shared-track interlocking/collision system. Cab is a perspective viewpoint with HUD, not a complete modeled interior. Freight loading is automatic; braking physics are simplified.
- Boarding figures represent groups rather than all individual passengers. Truck and walking modes remain planned.
