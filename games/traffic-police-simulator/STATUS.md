# Traffic Police Simulator 0.20.0

Android Test version code 38, az.demo.trafficpolice.test. Preserve the test signing identity and user profile. Godot 4.4.1. Includes the local 0.18.6 and 0.19.0 traffic and custody updates.

Driving HUD uses animated accelerator and brake pedals with three steering modes. Safe-area scaling and inverse input transformation apply to the entire canvas. Landscape only. Open the top settings control to change size, opacity or side inset.

QA: tools/driving_hud_smoke.gd checks 144 combinations with simulated insets, simultaneous throttle and steering, brake, release and control bounds. Run via godot --headless --script res://tools/driving_hud_smoke.gd --quit-after 3 -- --traffic-qa. Verify cutouts, font rendering, touch reach, saved profile and frame rate on physical hardware before production. Test build only.
