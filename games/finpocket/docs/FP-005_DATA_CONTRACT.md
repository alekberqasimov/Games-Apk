# FP-005 logical data, authorization and recovery contract v0.1
Proposed only; no physical schema, dependency, format or key migration approved.

| Object | Logical fields | Boundary |
|---|---|---|
| AuthPolicy | enabled, version, methods, inactivityLimit, maskPolicy | Device local, never portable |
| PinVerifier | KDF/version/cost, salt, verifier, protected retry state | Separate from backup, no plaintext PIN |
| AuthSession | generation, authTime, deadline, authorizedOperation | Process memory only |
| StorageGeneration | opaque ID, schema, key alias reference, state | Durable active pointer and recovery marker |
| BackupEnvelope | version, crypto/KDF IDs, bounded params, salt, nonce/header, ciphertext, auth tag | Authenticated metadata; no financial labels in clear |
| BackupPayload | schema, snapshot revision, counts, records, links, optional receipts/appearance | Encrypted logical snapshot, no device credentials |
| RestoreStage | ID, source version, validation revision, target generation, state | Private encrypted staging |
| ImportBatch | ID, keyed canonical file/row identity, state, accepted links, time | Encrypted provenance; no source path/raw archive |
| Receipt | ID, type, length, digest, encrypted object ref, journal ref | Generated name and validated content |
| ResetJournal | operation ID, generation, phase | Non-sensitive durable marker |

## Authorization and separation
LOCK_DISABLED / LOCKED / AUTHENTICATING / UNLOCKED / THROTTLED / RECOVERY_REQUIRED. Authenticate via approved policy; session never persisted. Lock, restart, change policy, reset or recovery invalidates generation. Gate reads and writes, including external file work, capture and sensitive notifications. Serialize lock and commit under shared authority; recheck immediately before durable activation. Background mask independent of grace. Existing encryption alone cannot prevent a privileged attacker or a UI bypass. Evaluate authenticated wrapping and legacy migration before implementation. PIN verifier, DB secret, backup encryption and dedup keys separated. Memory clearing best effort, no JVM guarantee. Failed auth and unavailable DB distinct. No automatic key recreation.

## Backup inclusion
Required: accounts, categories/hierarchy, entries, custom field definitions/options/values, audit, budgets, goals/movements, goal-wallet/transfer links, scheduled payments/resolutions. Preserve future P3 confirmed provenance and subscription version links; reject unsupported required schema, never silently drop. Optional after review: appearance/icon mapping, encrypted receipts, disabled rule definitions. Excluded: raw notifications, pending candidates, activation consent, source grants, dedup secrets/tokens, device keys/PIN/verifier/retry/session, provider grants, ad identifiers and fixtures. Destination generates fresh keys; retain its lock policy or require clean-install setup; capture/rules/reminders OFF. Encrypted manifest includes counts, currencies and dates. Clear header only necessary format metadata.

## Commands
| Command | Preconditions | Outcome |
|---|---|---|
| EnableLock/ChangePin/DisableLock | Fresh permitted auth, valid policy | Atomic change, invalidate sessions |
| Authenticate | Current policy and retry bound | Ephemeral generation or locked |
| Lock(reason) | Any state | Close session, jobs, hide snapshot |
| CreateBackup(scope,destination,auth) | Explicit selection, fresh auth if enabled | Consistent encrypted export; verified or failed |
| ValidateBackup(uri,secret) | Bounded authenticated parse | Validated encrypted stage or rejection |
| ActivateRestore(stage,expectedRevision,auth) | Valid stage, explicit replace, fresh auth | Recoverable generation switch |
| PreviewImport(uri,mapping) | Explicit selection, bounded parse | Errors, mapping, dedup review only |
| CommitImport(batch,rows,expectedRevision,auth) | Valid rows and duplicate decisions | Atomic ledger writes/audit/links |
| Attach/DeleteReceipt | Valid entry/type/size, authorized | Encrypted object/link consistency |
| ResetAll(scope,confirmation) | Fresh auth or separate destructive recovery | Close capture and durable cleanup; no data-read capability |

## Restore/reset invariants
Restore PRECHECK -> AUTHENTICATED -> STAGED_VALID -> CONFIRMED -> SWITCH_PENDING -> ACTIVE_NEW -> CLEANUP_COMPLETE. Original generation authoritative until new DB/attachments durable and validated. Restart reconciles durable marker; never new key with old DB or mixed attachment generations. Retain prior generation only until activation validated; bounded cleanup policy pending. SAF provider writes not guaranteed atomic; incomplete outputs disclosed, best-effort deletion. No readback means no verified-success label.
Reset writes marker before deletion, revokes active generation, cancels workers and closes store. Remove data, keys, staged objects, cache/prefs; resume cleanup before onboarding. External files and provider copies remain. Key deletion not an absolute forensic erasure promise. No automatic wipe on PIN failure.

## CSV proposed contract
UTF-8 canonical columns: schema_version, external_row_id, date_iso, kind, account_ref, destination_ref, category_ref, currency, amount_minor, note. Positive integer minor units, supported currency and ISO date; transfers need distinct same-currency accounts; no unknown target creation without explicit mapping. Plaintext warning. Distinguish machine interchange from spreadsheet-safe view: neutralize formula-like untrusted text including separators and full-width characters, quote/escape using reviewed parser; re-save may remove protections. Do not promise lossless CSV for escaped view; encrypted backup is authoritative. No formula evaluation. Invalid encoding, size, overflow, ambiguity or broken targets rejected. Idempotency scoped to canonical source/row and mapped content, not merely equal amount. No blanket undo after subsequent edits or links.

## Cross-package
OQ-P3-06 proposed direction only: accepted provenance and subscription metadata preserved; optional disabled rules; pending/keys/grants excluded. Capture obeys lock, restore and reset generations. Restore cannot reenable capture or OS reminders. Physical implementation and approvals open.
