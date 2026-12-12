# QA v1.8 Transit & Mobility

Date: 2026-12-13. Prior source blob f43485caa357cbc897a6a3d32551f89d87f8cd91; release source 43a40a311e9695b05d30c859e4414823ac891c75.

## Verified
- Chromium Canvas fallback portrait and landscape. Menu panel, collapsible sheet, larger joystick, real pointer-down/move/release controls and transport selection. Screenshots inspected.
- Reproduced the v1.7 automatic-truck walking conflict and verified independent walking and truck updates in v1.8. Invalid pedestrian spawn recovered to valid position. Manual train exit followed by walking passed; manual bus exit followed by walking passed. Movement verified by position changes.
- Bus boarding 24 passengers, accelerator-driven movement, automatic service to factory, passengers arriving at work, exit, return to walking. Both bus routes delivered and returned passengers during four-hour simulated offline progression. Total 392 conserved; previous 312 residents retained and new cohorts 40+40. Legacy save migration and release HTML smoke test passed.
- Final cosmetic title/branding update followed gameplay test; JavaScript syntax and final APK payload rechecked.
- APK ZIP CRC, DEX checksums, v2 signature/content digest, same signing certificate and package/activity, final HTML and versionCode 9/versionName 1.8 verified. APK SHA-256 8a3adf11423fa0b0661ec4d4c242a593a2199f08cfc4134bf864bbd24a46b777; Git blob 08a96982f82289371b27b63f14d5ad5d0bcb419a. ZIP fallback tested. Signing key excluded.

## Limitations
- No physical Android installation/update, native WebView localStorage, GPU performance or conventional Android SDK rebuild. Software-browser tests use a storage shim.
- Buses follow fixed graph paths with assisted steering, red-light stops and simplified movement; no unrestricted bus steering, full vehicle collision model or bus-to-rail transfer accounting. Stops display representative crowds, not a mesh per passenger.
- Current vehicle status and approximate arrival indicators are not a fixed timetable. Physical railway connections and shared-track collision protection remain deferred. The previous rail/road models remain simplified.
