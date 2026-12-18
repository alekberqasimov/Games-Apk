# Traffic Police 1.2.0-rc.1 test protocol

## Candidate scope
A public test-signature candidate, not production. Routes, fares and emergency tasks are game simulations. No hospital treatments, firefighting instructions, facility ownership, offline income or rescue rewards have been introduced.

## Automation and persistence
- Native viewport touch exercises an unopened police shift, all three off-duty bases and single-role starts/returns. Direct handlers, navigation and wallet are also checked while on police duty.
- The taxi gate proves 13 consecutive completed fares without forced depot return, duplicate-safe handoff, 20 deterministic origin/destination pairs, an RC2 save without taxi, RC1 save overlap protection, legal old active destination migration, a reloaded mid-trip fare and payment receipt preservation.
- The additional route gate drives the first three taxi routes and returns to depot in live traffic. It also drives the hospital-to-patient-to-hospital and depot-to-smoke-to-depot paths using the normal navigation/vehicle controller. Other automated checks reject moving and opposite-curb interactions, and require a stopped fire crew to complete the timed action. Existing 144-layout HUD and original smoke/packaging gates still apply.
- Existing `user://patrol_profile.cfg` route. Schema v2 keeps income and counters. Applies the current order cursor deterministically with a one-order override for inherited RC1 rides. A saved mid-work fire call restarts the activity timer without incrementing counts. A profile still on police duty cannot resume civilian jobs or earn from an old callback.
- Test key and application ID remain identical, version 54 is higher than 53. Official Android release signing and stable status are separate and not assumed.

## Physical Android gate
1. Install the new public-test APK over the signed 1.1.0-rc.1 public-test app without uninstalling. Verify balance, rank, garage and settings.
2. While on duty, walk to all bases. Confirm there is no work entry or civilian navigation target. Complete the police shift normally and leave the police car parked.
3. Take four taxi fares in a row. Observe a fifth offer; background/reopen during a completed handoff and mid-journey, then validate no extra payment. Return to the depot, confirm new police shift is available again.
4. Pick up and deliver a patient. Take the fire vehicle, remain at the smoke marker until the result is ready and complete the call; do a repeat and surrender the vehicle. Confirm neither gives taxi income and only one task is ever on-screen.
5. Cover Low and Ultra Low in a 20–30 min real session. Look for clear HUD, silhouettes, steady controls, ordinary traffic and no blocked road. Record device model, renderer/settings, version and observed outcomes. No physical tests are implied by a green CI.
