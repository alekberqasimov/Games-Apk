# Checkpoint — FP-000
Date: 2026-12-14
Stage: foundation / requirements baseline approved. Implementation: initial Kotlin domain calculation source and Android build scaffold only; not compiled or device-tested. No APK/AAB/ZIP delivered. No AdMob SDK or notification listener activated. No production policy approval. No live Play access.
Environment blocker: local Android SDK and Gradle unavailable. Next: FP-001 configure reproducible Android build (JDK17, SDK36, pinned toolchain), verify dependencies and build; implement localized Compose navigation and onboarding. Then Room ledger and custom fields. Run tests; capture actual build and signer checks; never label source as APK. See ROADMAP and compliance gates.

FP-SEC-001: Security requirements and test matrix added; Android manifest cleartext explicitly denied. No security tests, dependency scans, encryption or signing verified yet. FP-001 remains next.
