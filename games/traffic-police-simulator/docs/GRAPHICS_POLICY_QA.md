# Graphics policy and signal pass acceptance

## Player behavior

- **Manual is the default.** The profile chip cycles Low (30 cap), Med (45), High (60), and explicit Ultra Low (30). The mode/choice persists on restart; app launch, background/resume, heat and slow frames do not make the game change a manual preset. Android still owns thermal throttling, which can lower actual frame delivery without changing the setting.
- **Adaptive is optional.** While on foot, tap the separate mode chip to switch Manual → Auto min. Low → Auto min. Med → Manual. Adaptive starts at High and can lower after sustained slow frames; its floor is never Ultra Low. The selected floor persists, but the adaptive session cap resets at start. Tapping the profile chip in Auto restores the last saved manual preset.
- Legacy saves without a mode are Manual. A legacy explicit `ultra_low=true` is preserved; legacy Low is not rewritten to Ultra Low. New games default to Med.
- Low/Ultra Low are distinct: Low keeps 100 m camera range (vs 75 m Ultra) and targets 65% 3D resolution on Android (vs 50% Ultra). The onscreen HUD remains at native layout. Target FPS is a cap, not a measured handset frame rate.

## Measured native evidence

Godot 4.8, Linux cloud sandbox, same live game traffic signal scene. The A/B benchmark runs both versions A/B/B/A in one process over the same sampled 60 Hz times, including a manual signal window and pedestrian crossing lock. It verifies every physical head against the old implementation before timing. There were 116 heads, 35 junctions, 3,200 samples per timed pass and 371,200 lens comparisons. One run measured 81.63 μs per old signal update vs 21.30 μs per grouped update (~74% less CPU time for this pass). This is not a whole-game FPS, GPU, thermal, battery or on-phone measurement.

Manual vs adaptive hot/slow behavior is an adverse-frame fixture, not a physical heat test. Native touch tests confirm manual selection across recovery/resume and fresh/legacy/restart, both possible Adaptive floors, distinct Low/Ultra behavior, and no forced fallback. The 144-layout driving HUD gate should remain green. No Android display, high-temperature soak or battery result is implied.

## Physical Android follow-up

1. From the street, select High manually and check the adjacent badge says Manual. Fully kill and reopen; High must remain. Resume after backgrounding and again during slow rendering; the chip must still say High.
2. Select Low, kill/reopen and check the chip is Low, not Ultra Low. Explicitly select Ultra Low, then cycle back to Low to compare the render distance. Capture FPS and temperature on the actual phone separately from the chosen chip.
3. On foot enable Adaptive with the desired floor. Under sustained load it may settle at the floor but never below it. Touch the profile chip to restore the previous manual choice. Verify the driving dashboard still responds at the screen's cutout/safe area.

## Additional CPU hot path: crossing contacts

The pedestrian broad phase now preserves unchanged cell memberships between
traffic ticks; movement, visibility and a replaced actor update the same exact
contact buckets. Outside a vehicle pass there is still a fresh live scan.
`tools/walker_grid_ab.gd` compares the new index to the old rebuild over
70 actors and 1,200 paired queries, including live motion, visibility flips and
a freed/replaced actor (220,480 matching memberships). The same Godot 4.8
sandbox run measured 71.63 → 21.05 µs for this index pass only. These CPU-pass
measurements are not physical Android frame times, temperature or a
whole-game performance claim.
