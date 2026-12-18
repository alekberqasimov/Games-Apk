# 1.6.0-rc.6 Android Test / code 64 · packaging and device limits

The signed RC5 APK remains immutable and available for Android 5/6. RC6 is the separate Android 7.0+ candidate with the same Test package and certificate; eligible devices can attempt an update over RC5 without uninstalling or resetting a profile. The official engine's Android minimum changes from API 21 to API 24. Older devices cannot install this candidate.

## Exact Android artifact gates

1. Use the official [Godot 4.8 release](https://godotengine.org/download/archive/4.8-stable/) editor and Android templates, each pinned to the upstream asset SHA‑256, with Android SDK/build tools 36.1.0. Import on the same engine that exports the final file. GHA alone produces the APK.
2. Export the Test preset unsigned. Preserve all unsigned APK payload contents and compression, align native ZIP data at actual 16,384-byte offsets and non-native stored data at four-byte offsets, then sign the result once with the existing public Test fixture. Compressed native files still use normal installation-time extraction; aligned offsets alone do not establish compatibility.
3. Check the final signed APK with Android zipalign (-c -P 16), actual local ZIP offsets (including compressed libraries), both arm64 ELF PT_LOAD alignments and offset congruence, and the final Android manifest. Require minSdk 24 / targetSdk 36 and existing package/version/cert. Archive manifest.txt, manifest-xml.txt, zipalign-16k.txt, play-readiness.json, SHA-256, and Actions provenance. Independently verify the APK signature and published Git blob.
4. Pass old and new native regression scenarios and actual rendered/siren audio gates before uploading or publishing the tested APK. A build that fails these gates is not a delivery.

## What is covered

- Prior 48 vehicle / 70 crossing slots, 144 HUD layouts, full patrol and 7,200-tick driving soak, road routes, siren PCM/light cues, hire/resign/police/taxi/EMS/fire, and safety gates.
- [Manual and opt-in adaptive graphics](GRAPHICS_POLICY_QA.md) under slow frames, background/resume, legacy reads and new saves. Matched A/B signal and crossing indexes show CPU work reductions in those passes only.
- [Ownership/economy](PERSONAL_GARAGE_QA.md) uses five real handling models, actual touch controls, one visible own car, separate inventory/tank/parking/parts, sale confirmation, migration/receipts/restart and failed-write rollback. Delivery is to a free physical bay, not a timed towing cutscene.
- [Specialist radio](POLICE_SPECIALTIES_QA.md) routes work by active profile and awards a capped premium once on shift closure. The departmental ranks, four real upgrades, ordinary jobs, active legacy shift terms, and free rank-eligible police fleet selection are preserved.

## Explicitly pending

- No suitable attached Android/emulator/16 KiB runtime was available in the cloud. Static ELF and APK alignment are not a 16 KiB installation/launch test. Verify a real device reporting adb shell getconf PAGE_SIZE = 16384, then install and exercise startup, graphics, profile migration and driving. Verify ordinary 4 KiB phone installation as well.
- Manual graphics setting behavior is not a promise that Android never lowers FPS due to hardware or heat. Measure 20-30 min of driving on a named phone before offering a stable tag.
- No production AAB, credentials, signing, account/console activity, review, publishing or payment was attempted. A Test APK is not a Google Play build. Future release splits require their own native/install proof, content/privacy/listing and QA review. See [Play checklist](GOOGLE_PLAY_READINESS.md) and [Android 16 KiB guidance](https://developer.android.com/guide/practices/page-sizes).
