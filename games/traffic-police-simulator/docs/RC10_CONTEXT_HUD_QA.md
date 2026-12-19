# RC10: contextual walking HUD

Walking starts with one «Настройки» button. Expand for view, camera sensitivity, graphics quality, quality mode, reset and weather where available. Radio and nearby door/car access remain independent. Acquiring a new modal or entering the cab closes the menu. Unavailable citizen interaction is hidden.

Native Godot 4.8 headless evidence:
- 96 walking configurations across screen sizes, insets, proximity and menu state, with input hit ownership, layout bounds and radio transition.
- 144 driving layouts and the manual/automatic graphics, restart and prior settings checks.
- Radio and duty flows for police, medical and fire roles. Actual held pointer input in the service interaction smoke tests, plus clipped/cancelled radio touch.

On Android: install over the earlier Android Test build without uninstalling. Check radio request/accept/close; walking near a door or vehicle; stopped field exit; closing settings on transition; and driving controls after re-entry. Check a narrow/short landscape and a device cutout. Test 20–30 minutes for stutter and heat. This document does not claim phone testing.

## Local Android Test artifact

Built in Dot with Godot 4.8 and Android build-tools 36.1.0 from the RC10 change set. Verified Android Test package `az.demo.trafficpolice.test`, versionCode 68, SDK 24–36, same Test certificate as RC9, v2/v3 signatures, native static 16 KiB alignment, compressed file integrity and compiled Godot assets. The ZIP contains byte-identical APK contents. Physical Android acceptance is not recorded.

| Local file | SHA-256 |
| --- | --- |
| Traffic_Police_Simulator_v1.6.0-rc.10.apk | `0b7e3b570236d5289364bb0250ddc18be96e0845b9e9854dd584fad546642e47` |
| Traffic_Police_Simulator_v1.6.0-rc.10.zip | `63552b65208dd14f03a944bfa74d934ee338be0ead8bec33bcee4b934e782198` |

These checksums describe the locally built files. GitHub CI can produce different signed output; use the published checksums for that copy.
