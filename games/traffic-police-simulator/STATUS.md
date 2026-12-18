# Traffic Police 1.0.0-rc.2 — Android Test stabilization candidate

Branch `traffic-police-v1.0.0-rc.2`; package `az.demo.trafficpolice.test`, versionCode 52, existing test signer, no save-format changes. Includes the RC1 radio fixes and version preflight, and a fix for cars clipping the central regulator circle. Physical Android update/long-run acceptance is still required before a stable tag.

With the old left-turn controls, the vehicle footprint intersected the 1.28 m circle on 120 of 392 intersection connectors. Only while regulating, the occupied junction bends left turns earlier. Unattended junctions retain the original route geometry and timing. Do not enter manual mode in the middle of a reserved vehicle movement; on exit keep that car’s protected curve until it clears the junction. Lane IDs, endpoints and signal ownership are preserved. Continuous segment tests now find zero intersections across all 12,544 baked segments; minimum clearance from the officer's centre to the body is 2.15 m. In a live simulated congestion call 8 vehicles crossed under the officer's signals; automatic operation resumed afterward. Native cloud regression used Godot 4.8. The CI version remains 4.4.1, and official Android release is not authorized by this test build.

[Device acceptance procedure](docs/RC1_ACCEPTANCE.md) applies to RC2 as well.

---

# Traffic Police 1.0.0-rc.1 (Android Test; not stable)

Isolated stabilization branch: `traffic-police-v1.0.0-rc.1`, based on the 0.29 working tree at commit `3544c417678f7ceb230897ae54ba244e9d8fbb8a`. Earlier checkpoints below remain historical. App/update identity: `az.demo.trafficpolice.test`, versionCode 51; no save migration or public test signer change.

The 0.29 attempt reused code 50 and failed Actions run 50257154159 with “Version code must increase”. The workflow now derives the version and filename from the two export presets/project metadata and rejects a reused channel code before SDK setup. Publication is restricted to the intended branch and refuses a moved head.

A real radio menu on a short screen used to accept invisible commands and swallow drag events. The input fix clips hit-testing, gives the active finger explicit scroll ownership and suppresses command activation after a drag or cancelled press. The new `radio_touch_smoke.gd` uses real screen-touch events through the root viewport, selects the second crew, scrolls to a previously clipped action, dispatches it and observes crew movement. Baseline failed; patched cloud Godot 4.8 headless passed. GitHub Actions on pinned Godot 4.4.1 remains the Android Test build authority.

**Device gate (open):** install over the previous Android Test build without uninstalling; verify existing profile, pedals and radio on the actual phone, check dusk/night, play 20–30 min in dense traffic, then background/resume. Do not mark v1.0 stable or use production signing until those checks are recorded. See docs/RC1_ACCEPTANCE.md.

---

# Traffic Police v0.28.0: combined v0.27 and v0.28 development checkpoint

Active branch `traffic-police-v0.28.0`, based on the published v0.26.0 commit `08de32b91694506aa4d2f505ff85fe764fbb6b47`. VersionCode 50, the Android Test package and signing scheme retained. GitHub `main` remains on an older project version and is intentionally not overwritten.

Implemented in the source: three pursuit behavior profiles (ordinary, aggressive, wanted/stolen) with progressively greater resistance to surrender and small speed differences, while retaining the siren-optional close-range capture and existing backup. Introduced a rate-limited autonomous patrol investigation (one active autonomous task, no new vehicle or NPC objects, one scan per 55 seconds), using only observed wanted/stolen, red-light or 82+ km/h speeding evidence. The existing police crew drives to the incident, records an automatic on-scene result, returns to its original route and releases the vehicle. Lieutenant and above can enable/disable the issuing of new autonomous tasks from the radio; counts and crew status appear there. Real-world monetary fines are not generated.

Existing city collision, custody, pedestrian, priority and five-minute traffic tests retained. Native `AUTONOMOUS_PURSUIT_028_SMOKE_OK` and Android version/signature/CRC/ZIP tests are release gates. Advanced coordinated roadblocks, physical arrest animations, detailed police records and real-phone 20–30 minute stability testing remain pending. Do not claim release success before CI passes and exact APK/ZIP are published and verified.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50240892727 from 1174db0dc773ca1d439fc3f13481482ff9808b91. Artifacts: builds/v0.28.0. Physical Android acceptance remains open.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50270219253 from 27a08169416de266be42dd83c730aec27093c890. Artifacts: builds/v1.0.0-rc.2. Physical Android acceptance remains open.
