# Release Management Runbook v0.1
Proposed; no actual production release authorized. Keep original RELEASE_GATE.md controls.

## Roles
| Activity | Maker | Checker/approval |
|---|---|---|
| Scope, freeze and build | Developer | Product owner |
| Test and regression evidence | QA/developer | Independent reviewer for high-risk controls |
| Security audit and exceptions | Security assessor | Owner, with independent review |
| Privacy, terms and declarations | Owner/legal reviewer | Account owner |
| Signing/upload | Authorized release operator | Owner through protected environment |
| Production go/no-go, halt/resume | Account owner | Security/QA input |
Small team roles may be combined except independent security review and required owner authorization. Named staff/permissions pending.

## Sequential gates
G0 approved functional scope and explicit deferred features; G1 exact source, dependencies, version and artifact evidence; G2 functional, migration, offline, physical and accessibility tests; G3 security/crypto/privacy review, unresolved high/critical blocked; G4 owner-signed UAT and warning resolution; G5 signed production AAB, Play App Signing, current policy/Console declarations, internal test, applicable closed test and production access; G6 final owner go/no-go; G7 monitoring/hotfix readiness. Every mandatory gate PASS on exact candidate, N/A only reasoned non-applicability. G0-G7 not passed by prior debug CI.

## Execution
1. Create release record (ID, source SHA, versionName/code, package, target/min SDK, channel, scope, known limitations, approvers). Confirm build tool and dependency lock/provenance. No release key in untrusted build.
2. Run relevant P1-P5 tests, full core regression, migration/key-loss/low disk and 16KB native runtime, exact non-debuggable minified build. Capture evidence by SHA. No real user fixtures.
3. Verify signed AAB with owner upload certificate; validate bundle. Play-generated distribution APK signature differs from upload key; verify expected Play signing certificates using actual internal install. Private approved APK distribution requires exact signature, CRC and SHA256 and byte-identical ZIP; preserve immutable artifacts. Debug package never submitted.
4. Record policy checklist and owner-approved legal/privacy declarations. Confirm account eligibility and actual tester feedback; no simulated testers. No production submission without explicit owner approval.
5. First launch only after testing tracks and Console access; staged percentage updates available for subsequent eligible updates, not first publication. Proposed later update steps 5/20/50/100%, each subject to real evidence and owner approval, not automatic cadence.
6. Monitor aggregate crash/ANR reports, support, install failure, reconciliation and privacy/security reports. No hidden financial telemetry. Any credible data loss, disclosure, signature issue or unsafe permission stops expansion; investigate before resume.
7. Halt affected rollout where supported; already installed users may retain affected version. Prepare higher-version compatible hotfix after tests; no downgrade or destructive migration. If offline, no assumed remote kill switch. Preserve old evidence and give safe user guidance, never instruct protection bypass.

## Evidence record template
Release ID | SHA | versionCode | gate | test/tool version | device/API/page size | result PASS/FAIL/NOT RUN/N/A | restricted evidence location/hash | finding | reviewer | time UTC | decision/expiry. Secrets and actual personal records excluded from public repo. Artifact retention, support owner and thresholds await owner approval.
