# Games-Apk development protocol

Each game belongs in `games/<game-slug>/`. Keep its source, Android project, versioned APKs under `builds/`, README, STATUS, ROADMAP, CHANGELOG and QA documentation separate. Read the selected game's checkpoint before implementing the next version. Preserve working versions, package IDs, and save compatibility. Test changes, record limitations, update checkpoint and changelog, commit and verify. Never commit secrets or signing keys. Do not claim APK publication or device testing without verification. If user says continue, use the game named in the conversation; if ambiguous, identify it before editing. Do not overwrite other games.

## Delivery requirement
After every game update, provide the user with the actual versioned APK as a direct downloadable attachment/link in the current chat, along with its version number. Verify the file exists and its integrity before linking. GitHub source commits alone do not constitute delivery. If an APK cannot be built, explicitly report the blocker rather than claiming delivery.
