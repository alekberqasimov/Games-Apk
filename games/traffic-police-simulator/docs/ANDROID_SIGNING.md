# Permanent APK signing and update continuity

## Why this is required

Android requires the same package identity and compatible signing certificate to update an installed app. Keep `az.demo.trafficpolice` unchanged and increase versionCode for each public release. v0.13.2 and earlier disposable CI builds cannot be updated with a new key unless their original private signing key is recovered. Published APK certificates cannot reconstruct private keys.

## One-time setup (owner)

On a trusted Windows PC, install JDK 17 or newer and GitHub CLI; authenticate with `gh auth login`. Download the reviewed `tools/setup-signing.ps1` from this repository and execute it in PowerShell. It generates or reuses a local password-protected PKCS#12 key outside the repository and creates these GitHub Actions secrets via encrypted GitHub CLI transport:

- TRAFFIC_POLICE_KEY_ALIAS
- TRAFFIC_POLICE_KEY_PASSWORD
- TRAFFIC_POLICE_KEYSTORE_BASE64
- TRAFFIC_POLICE_CERT_SHA256

The script does not replace a complete existing configuration. It refuses to generate a new key when partial signing secrets exist but the original key is absent. Back up the original encrypted key and password separately and securely. Never upload them to the public repository or send them in chat. Only the public certificate fingerprint belongs in public release metadata.

## Release controls

Non-main branches use disposable keys for CI verification only. Main fails before export if signing secrets are incomplete, signs with the persistent key, verifies APK identity/version/signature, and compares the certificate SHA-256 to the configured fingerprint and every previous permanent-signed published release. Publication is prohibited for temporary signing. CI validates package/signature/checksum; a real device upgrade acceptance test remains required.

## First permanent installation

Do not promise in-place updates from legacy temporary APKs. If the old key is unavailable, Android rejects the first permanent-signed update. Back up any accessible game data first; uninstall the old incompatible app only if the user accepts possible loss of local progress. Install the first permanent APK. Subsequent newer APKs from the same signer and package should install as updates without deleting data.

References: https://developer.android.com/studio/publish/app-signing ; https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_android.html ; https://cli.github.com/manual/gh_secret_set
