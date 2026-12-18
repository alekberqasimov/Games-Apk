# Traffic Police v0.28.0: combined v0.27 and v0.28 development checkpoint

Active branch `traffic-police-v0.28.0`, based on the published v0.26.0 commit `08de32b91694506aa4d2f505ff85fe764fbb6b47`. VersionCode 50, the Android Test package and signing scheme retained. GitHub `main` remains on an older project version and is intentionally not overwritten.

Implemented in the source: three pursuit behavior profiles (ordinary, aggressive, wanted/stolen) with progressively greater resistance to surrender and small speed differences, while retaining the siren-optional close-range capture and existing backup. Introduced a rate-limited autonomous patrol investigation (one active autonomous task, no new vehicle or NPC objects, one scan per 55 seconds), using only observed wanted/stolen, red-light or 82+ km/h speeding evidence. The existing police crew drives to the incident, records an automatic on-scene result, returns to its original route and releases the vehicle. Lieutenant and above can enable/disable the issuing of new autonomous tasks from the radio; counts and crew status appear there. Real-world monetary fines are not generated.

Existing city collision, custody, pedestrian, priority and five-minute traffic tests retained. Native `AUTONOMOUS_PURSUIT_028_SMOKE_OK` and Android version/signature/CRC/ZIP tests are release gates. Advanced coordinated roadblocks, physical arrest animations, detailed police records and real-phone 20–30 minute stability testing remain pending. Do not claim release success before CI passes and exact APK/ZIP are published and verified.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50240892727 from 1174db0dc773ca1d439fc3f13481482ff9808b91. Artifacts: builds/v0.28.0. Physical Android acceptance remains open.
