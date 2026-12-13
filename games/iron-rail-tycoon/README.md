# IRON & RAIL — Hybrid Tycoon 3D

Offline stylized industrial tycoon and train simulator with one shared 3D world and economy. Russian UI. Current: v2.0.1 Stability & Traffic Fix (corrective prototype, owner Android acceptance pending).

## Android APK archive
- [Download v2.0.1](builds/v2.0.1/Iron_Rail_Tycoon_v2.0.1.apk) — same package/signing certificate as v2.0; export save before update
- [Download v2.0](builds/v2.0/Iron_Rail_Tycoon_v2.0.apk) — standalone app, not an in-place v1.x update
- [Download v1.9](builds/v1.9/Iron_Rail_Tycoon_v1.9.apk)
- [Download v1.8](builds/v1.8/Iron_Rail_Tycoon_v1.8.apk)
- [Download v1.7](builds/v1.7/Iron_Rail_Tycoon_v1.7.apk)
- [Download v1.6](builds/v1.6/Iron_Rail_Tycoon_v1.6.apk)
- [Download v1.5](builds/v1.5/Iron_Rail_Tycoon_v1.5.apk)
- [Download v1.4](builds/v1.4/Iron_Rail_Tycoon_v1.4.apk)
- [Download v1.3](builds/v1.3/Iron_Rail_Tycoon_v1.3.apk)
- [Download v1.2](builds/v1.2/Iron_Rail_Tycoon_v1.2.apk)
- [Download v1.1](builds/v1.1/Iron_Rail_Tycoon_v1.1.apk)
- [Download v1.0](builds/v1.0/Iron_Rail_Tycoon_v1.0.apk)

- [Current HTML source](app/src/main/assets/index.html)
- [v1.0](versions/v1.0/index.html), [v1.1](versions/v1.1/index.html), [v1.2](versions/v1.2/index.html), [v1.3](versions/v1.3/index.html), [v1.4](versions/v1.4/index.html), [v1.5](versions/v1.5/index.html), [v1.6](versions/v1.6/index.html), [v1.7](versions/v1.7/index.html), [v1.8](versions/v1.8/index.html), [v1.9](versions/v1.9/index.html), [v2.0](versions/v2.0/index.html)
- [STATUS](STATUS.md), [ROADMAP](ROADMAP.md), [CHANGELOG](CHANGELOG.md), [QA v2.0.1](docs/QA-v2.0.1.md), [QA v2.0](docs/QA-v2.0.md), [QA v1.9](docs/QA-v1.9.md), [APK checksums](builds/README.md)

Open Меню → Поезда to control the city express, regional express or freight train. Other trains return to autopilot. At Vostochny station select the regional branch before boarding. Swipe inside the cab to look around; ВПЕРЁД resets the view. Cycle camera to exterior and platform view at a stop. ТЯГА, ТОРМОЗ and ДВЕРИ operate the selected train. Overhead map drag pans, pinch zooms, and the rotate control changes its angle.

392 residents and seven rail passenger stops share the industrial economy. Legacy package az.demo.hybrid3d; v2.0 standalone package az.demo.ironrail. Android Studio SDK 35, AGP 8.7.3, JDK 17. Original signer unavailable; v2.0 has a new development certificate. Do not delete the legacy installation. Device QA pending; no signing keys in the public repository.

## v1.5 operations
The cab has modeled interior details and fixed trackside signals. Follow 35 and 20 km/h approach limits and line-specific cruise limits. Use the existing traction slider to drive below the posted limit. Clean manual legs earn $25. РЕЙСЫ opens the journal; СИГНАЛ sounds the horn and ЗВУК toggles sound. The signals represent station approach/service, not shared-track block protection. Device QA remains pending.

## v1.6 road and pedestrian mode
Open Меню → Транспорт and select truck or walking. Use the joystick and separate truck pedals; swipe to look; switch first/third-person camera. Stop at the mine to load ore, stop at the factory to unload into shared factory stock. 18 t capacity and $2/t delivery bonus. Enable automatic delivery on the central road between bays. Exit stationary truck or train at station; approach a stationary vehicle and use the entry action. Camera occlusion, approximate collisions and device QA remain open.

## v1.7 city and transfer mode
Use КАРТА to focus a district, ГОРОД to purchase civic services and road controls, ПЕРЕСАДКИ to inspect commuters. Use the walking joystick (БЕГ toggles running) or truck steering joystick and ГАЗ/ТОРМОЗ. МАРШРУТ selects a road destination; СТОП МАРШРУТ cancels assisted navigation. Services are built on fixed plots. Regional passengers transfer on foot from Восточный to Речной, take the municipal train to work, and return by the reverse journey. This is actual shared commuter accounting across separate rail lines, not physical shared-track routing. See latest QA for limitations.

## v1.8 mobility and menu
Open Меню for trains, trucks/walking, buses, city services, transfers, current vehicle status and map. Expand or collapse the lower upgrade panel. Walk with the larger joystick; automatic truck deliveries continue independently. Choose either bus and use ГАЗ / СТОП / ДВЕРИ. Buses steer along fixed roads automatically and carry up to 24 passengers. Exit only at a stop; the pedestrian spawns on a nearby valid spot. Rail graph and collision protection remain future work; see QA.

## v1.9–v2.0
Passenger trains share one reserved track block. East bus commuters can transfer to rail. The top clock opens world settings (automatic/day/night, graphics quality, save export/import and help). Transport and district shortcuts are available on the map. v2.0 is a separate Android app; automatic transfer of old native saves is not available. Native Android installation and GPU performance remain unverified. See latest QA and STATUS for exact scope.

## v2.0.1 corrective build
Separate bus-only loops and physical stops, ordinary road repair, D/R forward/reverse and separate gas/brake for truck and buses. Switch gear after stopping. Buses follow their lane; reverse is restricted, including a short backing manoeuvre at a stop. Export the v2.0 save before installing over it. See [plan](docs/PLAN-v2.0.1.md) and [QA](docs/QA-v2.0.1.md). Device acceptance remains pending, so v2.1 is frozen.
