# Checkpoint
- Candidate 0.1.0 First Patrol. Godot 4.4.1 + GDScript; GL Compatibility; separate package az.demo.trafficpolice.
- Native 3D prototype source committed. Twenty cars, signal phases, stop request, documents and career decision.
- CI build workflow added: .github/workflows/traffic-police-android.yml. It downloads exact engine and matching export templates, configures Java/Android SDK, imports, runs smoke, exports, verifies signer/package/native Godot library/CRC/ZIP identity, then uploads artifact. Actual run/export not yet verified.
- Corrected intersection admission deadlock in source (stopped upstream vehicles no longer count as crossing occupants), stopping speed clamp, and made smoke test exercise traffic and inspection without changing profile.
- Local runner has Java 21 but no Godot, SDK, or usable network DNS. Cannot export locally.
- Optional persistent signing secrets TRAFFIC_POLICE_KEYSTORE_BASE64, TRAFFIC_POLICE_KEY_ALIAS, TRAFFIC_POLICE_KEY_PASSWORD; without them CI generates a temporary debug key, so future test updates may require reinstall. Never commit private keys.
- No APK release claimed until actual artifact and publication are verified. Native device and visual testing pending.

- CI run 49147277286: real Godot 4.4.1 import and headless smoke passed (98,405 checks); Android export failed with blank configuration diagnostic. Added Android ETC2/ASTC import setting required by Godot Android project validation, verbose export diagnostics, and post-verification APK/ZIP publication step. Rebuild result pending. No APK yet.
