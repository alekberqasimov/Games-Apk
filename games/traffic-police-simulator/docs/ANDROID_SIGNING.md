# Android signing channels

## Test development (default)

The owner approved a permanent **public test-only** fixture at .github/test-fixtures/traffic-police/public-test-only.jks. It is deliberately not a secret and must never be used for a production app. Its blob ID is pinned in CI. Android Test uses package az.demo.trafficpolice.test, visible name Traffic Police Test, versionCode 20 for 0.13.3. Increment the code and name in both presets and workflow per version. CI verifies the APK certificate against the fixture and all prior same-channel publications; it also requires the package ID and increasing version code. Default push builds publish a standalone APK plus verification metadata under builds/vX.Y.Z. The first test install is separate from previous legacy apps and starts a separate profile. Later test updates should retain test-app progress; actual phone upgrade testing is still required. Anyone with the public test key can sign an APK claiming to be this test app. Install ONLY APKs from verified repository publications. Never store sensitive data in this test app.

## Official release

The original Android preset remains az.demo.trafficpolice. Official builds are manually triggered on main with channel=release. Configure protected Actions secrets using tools/setup-signing.ps1 on a trusted owner PC: TRAFFIC_POLICE_KEY_ALIAS, TRAFFIC_POLICE_KEY_PASSWORD, TRAFFIC_POLICE_KEYSTORE_BASE64, TRAFFIC_POLICE_CERT_SHA256. The official signer must NOT match the test certificate. Keep the private key and password backed up offline. The workflow refuses missing secrets, certificate mismatches and accidental rotation, and publishes to builds/release/vX.Y.Z. Never publish the production private key. No official release until signing and device acceptance are complete. Test and official profiles are isolated; any future save migration is a separate feature.

Legacy temporary APKs were signed with discarded per-run keys. Their signatures cannot be recovered from the APK. Do not uninstall an old app without accepting potential data loss. Installing the new separate test app does not remove the old app.

References: https://developer.android.com/studio/publish/app-signing ; https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_android.html
