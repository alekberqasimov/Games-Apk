# RC10: contextual walking HUD

Walking starts with one «Настройки» button. Expand for view, camera sensitivity, graphics quality, quality mode, reset and weather where available. Radio and nearby door/car access remain independent. Acquiring a new modal or entering the cab closes the menu. Unavailable citizen interaction is hidden.

Native Godot 4.8 headless evidence:
- 96 walking configurations across screen sizes, insets, proximity and menu state, with input hit ownership, layout bounds and radio transition.
- 144 driving layouts and the manual/automatic graphics, restart and prior settings checks.
- Radio and duty flows for police, medical and fire roles. Actual held pointer input in the service interaction smoke tests, plus clipped/cancelled radio touch.

On Android: install over the earlier Android Test build without uninstalling. Check radio request/accept/close; walking near a door or vehicle; stopped field exit; closing settings on transition; and driving controls after re-entry. Check a narrow/short landscape and a device cutout. Test 20–30 minutes for stutter and heat. This document does not claim phone testing.
