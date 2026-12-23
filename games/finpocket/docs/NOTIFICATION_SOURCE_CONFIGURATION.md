# Notification source configuration — v0.3.22 candidate

Google Wallet is the first catalogued diagnostic source. Android package: com.google.android.apps.walletnfcrel. Source selection is not payment parsing approval. No notification content is inspected in this increment. All real financial capture remains OFF.

## Owner sample checklist
- Enable purchase notifications in Google Wallet settings if available; use ordinary transactions rather than spending money solely to create samples.
- Provide expanded notification screenshot or exact title/body transcription, preserving wording, punctuation, currency and amount structure. Replace personal names, full or partial card/account numbers, OTPs and transaction identifiers with placeholders. Use fictional amounts if necessary but preserve formatting. Do not provide credentials or raw notification exports.
- Include different transaction types where available, app language, device Android version, and source app name. Three to five redacted representative examples are an initial fixture set, not proof of universal support.
- Review-only parser acceptance requires known positives, declined/refund/OTP/nonpayment negatives, currency/locale handling, no inferred missing amount, duplicate delivery and cross-source collision cases.

## Configuration policy
Settings contains Notification sources, Google Wallet switch, separate Android consent/grant and explicit session-only check. Count is in-memory notification events, not purchases. Future source profiles need versioned parser definitions, local configuration, explicit enable/disable, safe preview, mapping to existing accounts/categories and deduplication. No remote config activation, arbitrary package wildcard or automatic posting in this increment. Never put user notification samples containing personal data into the public repository.
