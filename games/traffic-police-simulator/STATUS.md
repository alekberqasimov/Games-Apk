# Traffic Police Simulator v0.26.0 - crew dispatch and driver intelligence

Branch `traffic-police-v0.26.0`; based on verified v0.24.5 published commit `f6870a6418059c5f406a6716ea8f61494a6600e7`. Android Test versionCode 49; package name and test signing preserved. This batch combines v0.25 crew commands with v0.26 driver interaction.

## Implemented
- Deterministic selected-unit priority with fallback to an available squad for backup, delegated incidents, escort, and district command.
- Directly cancel radio jobs and restore the crew's former patrol route without artificial clock expiry; free the incident victim and prevent spurious queue recycling. Backup arrival and dispatch completion/failure/recall counters are reflected in the radio panel.
- Correct radio modal lifecycle: queued dispatch and congestion actions close both the panel and floating close button together.
- Preserve oncoming traffic yield, siren lane clearance, occupied-junction reservations and manual police stop controls; annotate rules to protect future changes.
- New `CREW_DRIVER_026_SMOKE_OK` regression tests selected fallback, successful backup arrival, recall cleanup and patrol red-light policy, in addition to existing full-city / priority / traffic / custody / responsiveness tests.

## Release gate
CI Godot 4.4.1 smoke, visual preview, Android export, APK signature/manifest/CRC and ZIP identity must pass before direct APK/ZIP links. Real-phone 20-30 minute driving, UI, physical crowd and pursuit acceptance is not yet verified. `main` remains at historic 0.18.5 and must be merged only with a separate verified integration decision.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50238548145 from 2a305ef511b3596f003d709689b14484dc3e698a. Artifacts: builds/v0.26.0. Physical Android acceptance remains open.
