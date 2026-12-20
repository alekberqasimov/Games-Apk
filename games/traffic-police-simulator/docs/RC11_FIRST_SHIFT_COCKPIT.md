# RC11 · Guided first shift and instrument cluster

A fresh pedestrian profile now receives a recommendation at a real work desk, not an auto-hire or a teleport. The real map marker and distance point at the nearest of four eligible bases; arriving at another base updates the action. Once hired by police, an inactive shift points to the desk. Near the patrol vehicle the input says «В патрульную». On duty, «Рация» opens a short dispatcher instruction and the ordinary request/accept action. The crew picker and less frequent crew commands open via «Экипажи и команды». Existing roles, rank checks, inputs and payout conditions are unchanged.

The driving console keeps large pedals on the right and the chosen steering controls on the left. Siren/autopilot sit on the left of the top strip; the camera, «Пульт» and exit sit on the right. Five auxiliary switches appear only under «Пульт» (service-only switches still require permission). The lower central cluster reads actual speed, gearbox, RPM and fuel. The status card favors the current task rather than XP while the car is in use. No automatic camera change or mandatory steering preset.

## Checked in native Godot 4.8 on the Dot
- Native transformed touch on the fresh profile: work desk → start shift → named patrol-car button → primary cockpit → auxiliary switches → request an offer → accept the same dispatch and regain focus.
- 144 driving layouts: 8 viewports × 2 inset profiles × 3 steering modes × 3 control sizes (including open panel). Touch zones remained in bounds, clear of each other and the cluster. Gas/brake and steering input checked.
- 96 walking layouts. Real radio input for police, ambulance and fire. Collapsed/expanded crew panel tested with clipping, scroll, cancellation and one assignment. All three return-to-base duty flows and four police specialty scenarios passed. General native smoke completed; no physical phone was used.

## Check on a phone
Install **Traffic Police Test 1.6.0-rc.11, code 69** over the previous Test package (not the separate regular app). Do not erase an existing save. In a police shift approach the service car, tap «В патрульную», look for the low gauges and «Пульт», then try «Рация». New-player guidance requires an unemployed profile, not resetting a valued save. Actual Android installation, layout legibility, heat/long play and crash-free device behavior still need confirmation.
