# CI lessons and release gates

Read before every game change. Prioritize stable gameplay and Android performance over photorealistic smoke, fog and other cosmetic effects.

## Build 114 — GDScript type inference
Dynamic game members do not provide static return types. Use explicit types (e.g. `var connector_key: int = game.roads.connector_key(previous_edge, link)`) or explicit conversions rather than `:=` on dynamic calls. Review every new inferred variable before commit. Fix: 10237bf.

## Build 115 — stale climate assertion
Run 50027514501 failed at patrol.gd:7736: fog density was intentionally lighter in current rendering (0.024), while the regression expected >0.03. Fix 2bce2864 checks the actual configured density with approximate equality; fog enabled, rain disabled and visibility speed limit remain mandatory. Update related tests together with intentional rendering changes; never remove gameplay assertions just to make CI green.

## Mandatory workflow
- Read actual failed job logs and locate first script error/assertion before editing.
- Review dynamic types, changed constants, test fixtures and state cleanup together.
- Run Godot 4.4.1 import and native regression suite; require success markers and no script errors. Never bypass required gates.
- Keep changes focused; do not add features while CI is red. Record each new failure, cause, fix and prevention here.
- Require signed test APK, identity/version/signature checks and artifact availability before claiming build ready. Physical Android acceptance is separate.
- Preserve working controls, saved profiles and existing functionality.

## v0.24.4 Android touch/radio regression
Mobile input transformed touch coordinates into UI-local units but compared them with button global rectangles. Scaling and nested modal controls could make a visible radio button nonfunctional. Compare in each button's local coordinate system, including hold release, and assert a scaled modal tap in native smoke. Keep one CI build per source revision; do not remove traffic or custody regression gates. Regulator safety ring is visual/positioning only; lane routing remains unchanged and physical device behavior still requires acceptance.

## v0.24.4 CI failure 50064007160
Failed native smoke: CanvasLayer has `transform` but no `get_global_transform()`. Button global transforms are CanvasLayer-local; `_input` has already applied the inverse CanvasLayer transform. Fix hit-testing by applying only each button's inverse global transform to the UI-local point. The scaled UI test must round-trip via `ui.transform`, not a nonexistent CanvasLayer method. Treat secondary assertion failures as potentially cascading until the full native suite passes; never claim an APK on a red run.

## v0.24.4 CI failure 50064747129
All earlier runtime assertions recovered after the CanvasLayer fix. One new radio smoke assertion ran in the same frame as a dynamically shown PanelContainer: Godot defers nested Container sizing, so the real close button's global rectangle was not yet laid out. Use an explicitly sized radio-action probe in headless tests to verify scaled touch capture and pressed callbacks deterministically. Actual radio window layout remains a physical/UI acceptance gate, not falsely certified by this test.

## v0.24.5 radio modal driving/close stabilization
In v0.24.4, _physics_process advanced only civilian traffic while radio was visible, skipping step_driver_input and freezing the patrol vehicle. A scrollable modal also lacks a close control accessible when content exceeds the view. Keep driver motion/audio/lights and camera moving under radio, provide fixed floating close button, and assert the close-state in native smoke. Preserve the strict no-Codex source/CI workflow. Full driving acceptance on Android is pending.

## v0.26.0 release discipline
Prefer operationally minimal changes on actual 0.24.5 source: direct recall must restore patrol route and free the frozen case, selected-unit ordering must fall back if busy, dispatch menu closes all radio overlays. Add deterministic headless smoke for arrival, cancellation and emergency red-light policy. Do not claim unbuilt binary or physical Android acceptance; retain prior signed package identity and increment versionCode.

## v0.28.0 automatic patrol stability
Only real offense evidence may trigger a bounded autonomous task, never random civilians. Reuse traffic slots and patrol routing, clean up incident state and restore police goals. Distinguish the headless police cases from the in-device pursuit playtest. Require native and Android CI, preserve signing and increment versionCode before presenting exact APK.
