# Traffic Police Simulator 0.18.5

Android Test, version code 34, package `az.demo.trafficpolice.test`. This revision keeps the existing test certificate, profile and both detention choices.

The previous build, [0.18.4](builds/v0.18.4/), passed the original headless, preview, APK and ZIP checks. Four additional full-traffic trips exposed three long waits. When the siren was on, the patrol could hold the driver directly ahead at a green light. A driver behind the patrol could also block the first turn by stopping against its rear. The navigation changes preserve a following gap and let the leading car finish its normal turn.

The new automated gate runs four journeys with 48 vehicles, 34 pedestrians and manual takeover, including two siren runs. The publication record is in [builds/v0.18.5](builds/v0.18.5/). Check smoke.log, signature.txt, manifest.txt and SHA256SUMS.txt there. See [device checks](docs/CUSTODY_QA.md).

Android device acceptance is still open. The game resumes a trip beside the officer on restart, with the previous detention credit preserved. Vehicle doors are static and an assisting crew accepts custody without driving a separate prisoner transport vehicle.
