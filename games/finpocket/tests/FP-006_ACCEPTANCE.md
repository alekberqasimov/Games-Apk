# FP-006 acceptance matrix v0.1
All planned NOT RUN. Paid-model cases conditional on explicit owner approval; otherwise verify feature absent and record N/A with reason. Each run includes exact SHA, scenario fixture, API/device, result, evidence and remediation.
| Test | Requirement | Expected acceptance |
|---|---|---|
| Q001 | FP6-001 | Fresh install and opt-out: essential functions unchanged. |
| Q002 | FP6-002 | Synthetic fixtures, edits/reversals: no false or duplicate reward. |
| Q003 | FP6-003 | Inspect catalog; every reward cosmetic/nontransferable. |
| Q004 | FP6-004 | Boundary day, DST, clock change and skipped day tests. |
| Q005 | FP6-005 | Re-evaluate same event and restore: idempotent. |
| Q006 | FP6-006 | Disable/reset rewards; reconcile balances before/after. |
| Q007 | FP6-007 | Reverse qualifying entry; current status recalculated; history labeled. |
| Q008 | FP6-008 | Reduced motion, background and lock tests. |
| Q009 | FP6-009 | Deny/revoke and repeated reminder tests; no sensitive content. |
| Q010 | FP6-010 | Manifest/network inspection of ad-free and disabled configurations. |
| Q011 | FP6-011 | Simulate eligible/ineligible regions, prior state and required form. |
| Q012 | FP6-012 | Consent unavailable/false/error: zero ad loads; ledger usable. |
| Q013 | FP6-013 | Repeated callbacks and rotation: one bounded initialization/load per lifecycle. |
| Q014 | FP6-014 | Revoke while request in flight; no post-revocation display. |
| Q015 | FP6-015 | Toggle each independently; no side effects. |
| Q016 | FP6-016 | Static interface and inspected authorized test traffic. |
| Q017 | FP6-017 | SCA/SBOM, permission diff and traffic review. |
| Q018 | FP6-018 | CI configuration check; test creative observed on device. |
| Q019 | FP6-019 | Touch, insets, 200% font and accidental-click review. |
| Q020 | FP6-020 | Navigate all excluded screens; no request/display. |
| Q021 | FP6-021 | Cold start, back, save, error, exit tests. |
| Q022 | FP6-022 | Inject failures and reconnect; no crash/obstruction. |
| Q023 | FP6-023 | Accept/decline/skip; no coercion and no ledger mutation. |
| Q024 | FP6-024 | Duplicate, late, canceled and forged callback tests. |
| Q025 | FP6-025 | Background, rotation, repeat request and limit tests. |
| Q026 | FP6-026 | Race reset/lock and ad callback; core unchanged. |
| Q027 | FP6-027 | Compare data inventory/manifest/SDK configuration with declarations. |
| Q028 | FP6-028 | Simulate offline/expired entitlement; records and safety functions accessible. |
| Q029 | FP6-029 | Entitlement changes never remove records or block core. |
| Q030 | FP6-030 | Configuration absent: no purchase CTA or hidden paid feature. |
| Q031 | FP6-031 | Test product unavailable, locale and purchase terms. |
| Q032 | FP6-032 | Pending, cancel, duplicate callback, acknowledgement and refund tests. |
| Q033 | FP6-033 | Test reconnect, restore, expired/revoked and offline cases; no permanent false entitlement. |
| Q034 | FP6-034 | Purchase/renewal and tracker records independent. |
| Q035 | FP6-035 | UX review and cancellation path; no blocked core features. |
| Q036 | FP6-036 | Release-like Macrobenchmark, report P50/P95 and iterations; no fake placeholder ready. |
| Q037 | FP6-037 | Report denominator, period, device and distribution; insufficient data marked unmeasured. |
| Q038 | FP6-038 | Build size report with ABI/native/SDK breakdown. |
| Q039 | FP6-039 | Airplane mode, unavailable service, slow network and reconnect. |
| Q040 | FP6-040 | Seed 100/10k/100k synthetic entries; correctness, latency and memory tests. |
| Q041 | FP6-041 | Repeat fixed dataset scenarios; compare exact totals. |
| Q042 | FP6-042 | Frame timing/thermal/battery and background worker inspection. |
| Q043 | FP6-043 | Stress rotation, scrolling, low-memory and full-disk tests. |
| Q044 | FP6-044 | Macrobenchmark frame timing across 60/90/120Hz where available. |
| Q045 | FP6-045 | Compare pre/post optimization exact monetary and link reconciliation. |
| Q046 | FP6-046 | Runtime instrumentation, static alignment and minified smoke evidence. |
| Q047 | FP6-047 | Resource coverage, plurals and currency/date roundtrip. |
| Q048 | FP6-048 | TalkBack and touch audit of all primary flows. |
| Q049 | FP6-049 | Screenshot/interaction matrix; no hidden Save/Cancel. |
| Q050 | FP6-050 | Measure both light/dark and all skins; record exceptions and remediation. |
| Q051 | FP6-051 | TalkBack and no-motion chart test against ledger. |
| Q052 | FP6-052 | Exercise primary routes in all modes/skins; reconcile data. |
| Q053 | FP6-053 | Disable animation, OS scale zero; actions and results immediate/usable. |
| Q054 | FP6-054 | Cancel/rotate/kill/error scenarios; verify recovery guidance. |
| Q055 | FP6-055 | No visual/runtime source changes in documentation commit. |
Exit: achievement contracts, consent/SDK test-only device tests, optional billing sandbox if approved, scale benchmarks, accessibility matrix, independent security/privacy and production gates. Prior debug build not evidence of these tests. All real data excluded.
