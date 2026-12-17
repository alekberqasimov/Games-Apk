# Traffic Police Simulator v0.22.0-B | Wider-city TEST candidate

Base: v0.22.0 22-A (Test code 40). Candidate: Android Test code 41, v0.22.0-b, same Test package/signing. No production release.

## Implementation
- Expand road graph from 5x5 (25) to 7x5 (35) junctions, and 96 to 140 directed lanes, while preserving the original 25 node IDs and first 96 lane IDs. The 16 old second lanes retain their IDs and pairings; eight new second lanes extend the outer avenues (24 total).
- Expand west/east to x=-252/+252, keep north/south at z=-168/+168, and update collision/road footprint, scene ground, asphalt, sidewalks, markings, minimap and static district tiles.
- Add West/East outer districts and procedural low-detail blocks. Keep 48 vehicles, 34 pedestrians, and existing scene spawn points, controls, career, profile schema and save package.
- Keep the pedestrian population on existing 25 crossing nodes to avoid increasing actor count, while new junctions get static markings and traffic lights.
- 174 street-light fixtures vs 120, with the same pool of only eight actual lights and bounded nearest-light updates.
- All existing smoke tests, route equivalence checks (140*141=19740 pairs), native Android build, test signing, ZIP integrity and published Test APK remain mandatory. Physical 15-minute driving acceptance not yet verified.

## Release gate
This branch is test-only. Do not merge to the stable branch or label production-ready until CI passes and owner confirms real Android driving stability.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 49902250172 from 1ae5b5e02ebc57eabdb255f2ee5bf163759b094c. Artifacts: builds/v0.23.5. Physical Android acceptance remains open.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50028835321 from a22e2bd97a788116cfcca5b8bd866cbfecf51cd3. Artifacts: builds/v0.24.0. Physical Android acceptance remains open.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50031917206 from 2c04f0e758c53fece7f8e657502f601e7105dde3. Artifacts: builds/v0.24.1. Physical Android acceptance remains open.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50046713628 from fcae4b26c14f6e2ccaed6c619987dda822318fd3. Artifacts: builds/v0.24.2. Physical Android acceptance remains open.
