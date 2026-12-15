# Checkpoint
- v0.13.1 owner confirmed stability; v0.13.2 Android test APK published d22a6b787206aa1cf3f4b40ebdcfb958bd66eb74. Owner reported a boxed-in patrol car unable to escape and tablet layout still unsatisfactory.
- v0.13.3 candidate (code 20): explicit stopped-car “На полосу” action, bounded 38m search over directed lane centers, clearance at current pose and ±0.9m, exclusion of junction ends, 3s cooldown, no relocation of others or change to career/active mission/beacons. Reverse escape remains available. Tablet redesigned as two-column six-card evidence workspace with separate case summary, visible filter buttons, selected charge labels, clear and batch selection. Preserve earlier enforcement, history, garage, dispatch and save data.
- CI required: native LANE_RESET_SMOKE_OK and TABLET_LAYOUT_SMOKE_OK plus prior smoke, signed APK publication. Physical device and tablet acceptance pending.
- Next: v0.14.0 police operations after owner acceptance.

## Permanent Android signing gate
- Owner requested installation of new APKs over previous versions without uninstalling. v0.13.2 was signed with a disposable CI key; its private key was not retained by the workflow. A matching update cannot be produced from the published APK alone.
- v0.13.3 gameplay source passed native smoke, export and signature checks in branch run 49520318145 (disposable CI-only signer). Main publication now requires a persistent owner-controlled keystore and pinned SHA-256 certificate; no temporary fallback for main.
- BLOCKED: repository Actions secrets must be configured once by owner/admin. The connector has no secret-management endpoint. Use tools/setup-signing.ps1 outside repository, retain encrypted keystore and password offline. No private signing material committed.
- First permanent-signed installation will require one-time migration/reinstall from incompatible temporary builds; future updates preserve app data if same package ID/certificate and ascending version code. Actual device upgrade test required.
