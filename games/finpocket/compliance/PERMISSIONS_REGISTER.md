# Permissions and disclosure — candidate 0.3.16-rc1
Source inspection: 9aeab135cac21bce58156be8b26b15eb699e88ea, 2026-12-15. Main manifest only; merged release/UAT manifest and runtime acceptance remain mandatory.

| Declaration | Purpose | Required verification |
|---|---|---|
| USE_BIOMETRIC | Optional native device authentication | Secure device requirement, credential fallback, lock lifecycle; no claim of cryptographic key binding |
| POST_NOTIFICATIONS | Optional generic local daily review (API33+ runtime grant) | Explain before prompt, denial/revoke safe, no financial content |
| RECEIVE_BOOT_COMPLETED | Re-arm enabled local reminder after reboot | Disabled reminder stays disabled; test boot/time changes |
| MainActivity exported=true | Launcher | No unintended exported data paths |
| ReminderReceiver exported=false | Local reminder and system events | No ledger/DB access or sensitive extras; verify delivery behavior |

Main manifest explicitly disables Android backup and cleartext traffic and supplies data extraction rules. No INTERNET, READ_SMS, contacts, location, broad storage, accessibility service or notification listener declared. User-directed SAF file picker does not require broad storage. Inspect merged manifests and dependencies before asserting absence in actual APK. Current reminder is inexact, not per-payment delivery guarantee. Existing optional bank notification capture, AdMob/UMP, billing and receipt attachments are future/proposed features; no permission or disclosure approval implied. Do not present planned access as existing functionality. If enabled later, re-evaluate consent, least privilege, data flows, revocation and policy before shipping.
