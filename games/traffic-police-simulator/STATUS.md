# Checkpoint
- v0.13.1 owner confirmed stability; v0.13.2 Android test APK published d22a6b787206aa1cf3f4b40ebdcfb958bd66eb74. Owner reported a boxed-in patrol car unable to escape and tablet layout still unsatisfactory.
- v0.13.3 candidate (code 20): explicit stopped-car “На полосу” action, bounded 38m search over directed lane centers, clearance at current pose and ±0.9m, exclusion of junction ends, 3s cooldown, no relocation of others or change to career/active mission/beacons. Reverse escape remains available. Tablet redesigned as two-column six-card evidence workspace with separate case summary, visible filter buttons, selected charge labels, clear and batch selection. Preserve earlier enforcement, history, garage, dispatch and save data.
- CI required: native LANE_RESET_SMOKE_OK and TABLET_LAYOUT_SMOKE_OK plus prior smoke, signed APK publication. Physical device and tablet acceptance pending.
- Next: v0.14.0 police operations after owner acceptance.

## Test APK update channel (owner approved)
- Native gameplay v0.13.3 passed CI (runs 49520318145 and 49523360494). Owner requested a fixed test signer until production signing is configured.
- Default push builds use Android Test preset, package az.demo.trafficpolice.test, code 20, pinned public test fixture blob af8bab9be9fa2a143a857e6abb4724ad5501647a. Separate app data and no overwrite of legacy app or official package. First installation creates a new test profile; later test updates require identical signer and ascending version code. Never trust unofficial third-party test APKs: the test signing key is public.
- Official Android preset remains az.demo.trafficpolice; manual release channel requires four owner secrets, rejects public fixture certificate, checks previous release certificate and version. Official releases publish separately under builds/release/.
- CI publishes only direct verified APK and checksum/metadata. Do not claim publication before verifying binary exists on main. Device install/update acceptance remains pending.
- Next gameplay milestone v0.14.0 after acceptance.
