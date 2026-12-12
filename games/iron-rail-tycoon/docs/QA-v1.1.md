# IRON & RAIL v1.1 — Passenger Edition

Android 7.0+; offline, no permissions, ads, external libraries or network calls. Install the development-signed APK over v1.0 (same package az.demo.hybrid3d, original development certificate; versionCode 2). Do not uninstall the earlier app if you want to keep progress. Android installation and real-device storage have not been verified here. The HTML version can also run in a current browser; storage support for local files depends on the browser.

## What is new
- Expanded stylized procedural 3D valley, six houses, two passenger stations, separate freight and passenger railway loops.
- Express mode: manual throttle, gradual acceleration/braking, assisted stop at platforms, door/boarding action, and automatic dispatch. Choose Express > За руль. At a stop, press Посадка if enabled, then increase throttle. Press Автопилот to return to automatic service. The view follows the selected train; orbit and zoom remain available.
- 72 residents cycle between home, train, work and the return queue. Passenger delivery earns $4 per person and shifts affect both ore extraction and processing; productivity ranges from 55% to 125%. A passenger train upgrade adds 12 seats. Animated figures represent groups, not one mesh per resident. Shift durations and route distances are simplified gameplay abstractions, not a realistic timetable.
- Existing freight, mine, factory, contracts, local save and up to four hours of offline simulation retained. Offline passenger operations run automatically, including if manual mode was left enabled.
- Same save key and old fields retained; new fields receive defaults when migrating from a v1.0 save.

## Build from source
Open in Android Studio with Android SDK 35, AGP 8.7.3, Gradle compatible with AGP, and JDK 17. Build APK(s). The included release is a development-signed WebView wrapper APK based on v1.0, not a Google Play release or a Gradle build executed in this environment. A separate production signing setup is required for distribution. The private development signing key is not distributed.

## QA and limitations
- Chromium mobile portrait and landscape, software-projected 3D fallback: rendered screenshots, release HTML tested without diagnostics, live throttle travel, assisted docking, boarding, upgrades, economy, 4h offline simulation, population conservation, storage-shim save/reload and v1.0 save migration. No uncaught JS errors during tests.
- Browser policy blocked localhost and WebGL was disabled for the tests. Native WebView persistence, installation and GPU performance on a physical device remain unverified. APK ZIP CRC, DEX SHA-1 and Adler-32, APK v2 digest and RSA signature verified. Existing development signing identity retained.
- No first-person cab, free-walk, autonomous truck system, realistic door animations, full timetable, day/night or audio yet. Some people and truck animations are representative. The passenger train uses the same stylized 3D geometry and camera as the tycoon world. The software renderer may have occasional depth-sorting artifacts; economic balance is provisional.
