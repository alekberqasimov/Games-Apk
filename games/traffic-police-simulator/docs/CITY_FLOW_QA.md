# Traffic Police Test 0.19.0 | City traffic checks

Godot 4.4.1 headless, Android Test package `az.demo.trafficpolice.test`, version code 36. Tests ran against the source tree and again against the game assets read back from the signed APK. The route, transfer and crossing logs matched. Physical Android installation, rendering, thermal load and touch response remain open.

## Station routes

The same four start positions used 48 traffic vehicles, 34 pedestrians, one manual override, automatic braking and a five-second intake. The timer below covers the drive up to the stop. Each drive at 20 and 60 physics steps per second completed without an overlap or a collision. The game still checks the next lane, any active crossing and the intersection reservation before entering.

| Start | Siren | 0.18.6 at 60 Hz, s | 0.19.0 at 60 Hz, s | 0.19.0 at 20 Hz, s |
| --- | --- | ---: | ---: | ---: |
| 0 | Off | 136.98 | 113.12 | 136.05 |
| 38 | On | 101.03 | 87.30 | 81.20 |
| 57 | Off | 207.62 | 121.13 | 88.25 |
| 92 | On | 64.32 | 57.78 | 57.50 |

The earlier drive from lane 57 needed a longer diagnostic run because it exceeded the 200-second test limit. The new run passed the original limit. Mean driving time across the four 60 Hz scenarios changed from 127.49 to 94.83 seconds. These four repeatable routes do not cover every traffic pattern.

## Crossing and traffic behavior

Walkers may start together on separated tracks during a short part of the signal cycle. The crossing stays reserved through the last exit. A walker delayed for 45 seconds can also start on a free crossing during the red signal for north-south traffic. Vehicles must continue to wait for an active crossing even if the nominal phase changes.

A separate 450-second fixed-step city run exercised all 34 pedestrians. Each began at least five crossings. Vehicle lane transitions increased from 800 to 918. There was a trade-off in the same scenario. Completed crossings decreased from 275 to 229, and the longest wait after a walker became ready increased from 29.7 to 52.84 seconds. Monitor pedestrian waits as well as vehicle throughput when tuning future signals.

The crossing smoke test compares 952 indexed footprint checks with a full scan, including hidden bodies and negative coordinates. It checks movement between map cells, lane changes, the two-person reservation, countdown accuracy on all 96 lanes and 80 independently updated signal lights. The 600 fixed parts of the poles, signal housings, sockets and zebra markings use 100 local render groups. This is a scene count. The graphics driver decides actual draw calls.

## Backup and saved progress

At 60 Hz, two crews completed the three-case queue in 482.23 simulation seconds, previously 661.60. At 20 Hz the new time was 421.05 seconds. Each test leaves the player free after confirmation of the five-second field handoff. No station bonus was added.

A separate isolated profile saved a pending handoff in 0.18.6. The new build resumed the pickup and restarted again after boarding. The next load showed one completion with the same reputation. Balance, rank, quality, controls, sensitivity, debts and an earlier protocol survived the upgrade.

## CPU timing

Run the benchmark with an isolated profile and no other game instance. The loop advances the whole city at 60 physics steps per second, skips 300 warm-up steps and times 2,400 calls to `advance_traffic`. Values are medians of three runs per version on the same host using the respective APK game data. The two versions simulate differing traffic patterns after the common start.

| Elapsed time per step | 0.18.6 | 0.19.0 |
| --- | ---: | ---: |
| Mean | 1.711 ms | 1.364 ms |
| Median | 1.600 ms | 1.304 ms |
| 95th percentile | 2.255 ms | 1.731 ms |
| 99th percentile | 3.377 ms | 2.157 ms |

These measurements exclude rendering, phone GPU work and the Android runtime. No phone FPS is inferred.

## Reproduction

From the Godot project folder run the following commands. Omit `--physics-60` for the 20 Hz timing tests. Check for script errors and require the completion markers even when the executable returns zero.

```sh
godot --headless --editor --import
godot --headless -- --smoke
godot --headless --script res://tools/city_flow_smoke.gd --quit-after 3 -- --traffic-qa
godot --headless --script res://tools/traffic_route_smoke.gd --quit-after 3 -- --traffic-qa --physics-60
godot --headless --script res://tools/crew_transport_smoke.gd --quit-after 3 -- --traffic-qa --physics-60
godot --headless --script res://tools/city_benchmark.gd --quit-after 3 -- --traffic-qa
```

For physical checks, follow [the Android checklist](CUSTODY_QA.md). Include a busy junction on a wet road, the signal countdown, two walkers clearing at different speeds, both siren settings, a long shift, and the three graphics profiles.
