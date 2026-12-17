# Traffic Police v0.24.4 - functional stability checkpoint

Branch: `traffic-police-v0.24.4`; base v0.24.3 published commit `67ac211cefcbcdf895335a78203586c95fbc9709`. Android Test code 47, Godot 4.4.1.

## Changes
- Fix touch hit-testing across scaled, translated, nested UI controls; use button-local transforms for screen touches, hold cancellation and radio actions.
- Radio accessible while driving; scrollable, bounded panel. Add scaled-touch and moving-car radio native regression.
- Mark a traffic-jam intersection with a 1.28 m central safety ring; require entry within 1.5 m to start control, snap officer to exact centre and keep stationary while regulating. All civilian routes, clearance and signal reservations remain unchanged.
- Regression verifies marker placement and size; existing traffic signals, vehicle, pedestrian and custody smoke tests remain mandatory.

## Verification
Source changes prepared for GitHub Actions workflow. CI native tests, signed Android Test APK, ZIP identity, versionCode and signature require a successful run. Physical Android touch, FPS and traffic flow acceptance is still open. Do not classify as production release until verified.

## Android CI build
Godot 4.4.1 test gates, signed APK and byte-identical ZIP passed in Actions run 50065540996 from 7b99c025775138e1d3d968998715e8f645da8201. Artifacts: builds/v0.24.4. Physical Android acceptance remains open.
