# Traffic Police Simulator v0.24.3 — performance source candidate

Branch: `traffic-police-v0.24.3`. Parent: `69ae6097ac72e43ea0ba6949ea29896fff7db05e` (published v0.24.2). Test version code 46; package IDs and signing configuration unchanged.

## Implemented
- Dispatch congestion search now counts all directional queues in a single vehicle pass instead of rescanning each junction; HUD uses one fresh snapshot instead of three scans.
- Visual signals reuse an exact per-junction two-axis mask within each traffic tick, retaining pedestrian priority and manual phase timings.
- Reuse ordered vehicle and emergency-unit scratch arrays with the same sorting and simulation order.
- Add queue/signal equivalence and strict boundary regression to native smoke; align project/export/CI version metadata.

- Reuse the live traffic grid for complete pedestrian crossing clearance and narrow the pedestrian point query to its exact conservative hit radius; retain all footprint checks and full-scan fallback. Add indexed vs full-scan native regression.

## Verification and next action
Source checkpoint 0139ac284e3e443aa3c47ef835c028524e56517b; owner now authorizes native CI and Android Test build. Actual phone FPS improvement is unmeasured. Last verified APK remains v0.24.2 (Actions run 50046713628; source fcae4b26c14f6e2ccaed6c619987dda822318fd3). See builds/v0.24.2/CI_BUILD.txt.
Next: native smoke and signed Android Test build, then 15-minute real-device driving/traffic acceptance, including manual signals, pedestrians, custody and save upgrade. No production release.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50050715037 from 7eeda82667f8233cfc0351bc77aa662120d33da3. Artifacts: builds/v0.24.3. Physical Android acceptance remains open.
