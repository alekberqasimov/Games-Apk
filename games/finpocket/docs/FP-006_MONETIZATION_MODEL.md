# FP-006 commercial options and entitlement/ads boundaries v0.1
Proposal; no prices, provider accounts, revenue targets or paid scope approved.

## Alternatives
| Model | Upside | Cost/risk | Recommendation |
|---|---|---|---|
| A: ad-free free MVP | trust, offline simplicity, fastest privacy QA | no direct revenue | recommended initial UAT/release baseline until readiness |
| B: free with consent-gated limited banners | potential ongoing revenue without paywall | SDK/privacy/latency/UX risk and variable fill | optional pilot only after security and owner approval |
| C: free + one-time ad-free/cosmetic upgrade | clear purchase, lower recurring obligation | entitlement verification, refunds, limited repeat revenue | assess after actual user demand; separate scope |
| D: free + optional Premium subscription | recurring revenue potential | ongoing value expectation, churn, billing/backend and compliance burden | defer unless ongoing differentiated value proven |
No market data or conversion assumptions to support a forecast. Do not invent probability of success. No mandatory watching or paid access to security/export/reset, and no monetization of user finance data.

## Proposed capability matrix (not approved)
| Capability | Free | Proposed Premium |
|---|---|---|
| Record/read/edit ledger, wallets, budget, goals, calendar, core reports | yes | same |
| Capture review and supported subscription tracker | same approved scope | same |
| Lock, encrypted backup/restore, CSV, reset and existing record access | same approved scope | same |
| Locale, accessibility, reduced motion, basic skins | yes | same |
| Optional additional cosmetic packs/report presentation | baseline | proposed extra |
| Banner | only if model B approved and eligible | none |
No caps on access to existing data from entitlement changes. Existing technical record limits are not pricing limits. User's personal subscription tracker and app purchase entitlement separate.

## Ad gate
OFF -> ELIGIBILITY_CHECK -> CONSENT_REQUIRED/UNAVAILABLE/ELIGIBLE -> LOAD -> READY -> DISPLAY -> DISPOSED. Only current generation and allowed placement when foreground, unlocked, approved audience/provider config, connectivity and UMP canRequestAds are valid; no cached app-only consent substitute. FinPocket proposes fail closed on consent refresh error even where SDK may permit prior consent. No duplicate calls. No mandatory interstitial/app-open. No ads near entry/confirmation, safety and data-management controls. On revoke remove current ad and block stale callbacks; SDK-level data handling validated independently. No real SDK configuration in docs.

## Logical contract
AdPolicy(featureEnabled,buildMode,placement,consentGeneration,eligibility,screenState), AdAdapter(request/clear/dispose) has no domain snapshot argument. RewardGrant(rewardId,attemptId,completedAt,catalogVersion) local cosmetic only, exact idempotency. No ledger write. SDK automatically collected data is assessed and declared, never assume zero transmission. Premium optional object Entitlement(productRef,status,verifiedAt,expiresAt,policyVersion); billing credentials/tokens isolated, never in journal or logs or portable backup. Backend verification preferred subject to separate architecture review; don't claim server verification exists. Only PURCHASED and verified grant; handle acknowledgment, restore, renewal, revocation and pending state. No new in-app sales until owner approval.

## Metrics and decision gates
Use synthetic/test ads in dev; after approved pilot compare opt-in, no-fill, cold-start and jank deltas, accidental tap reports, retention/complaint trends and privacy incidents. Data only aggregate platform reporting where available, no financial telemetry. Illustrative gross ad revenue = eligible ad impressions / 1000 × observed eCPM; eligible impressions already account for fill. Net requires fees/taxes/costs; do not combine with subscription revenue without observed data. Premium gross = actual verified paying users × realized price per billing interval, adjusted refunds/fees/taxes; trial/pending not paid. No revenue estimates now. A/B only after lawful privacy review, no sensitive segmentation. Suspend ads on leakage, policy violation or material regression; preserve offline ledger. Owner approves pricing, regions and model.
