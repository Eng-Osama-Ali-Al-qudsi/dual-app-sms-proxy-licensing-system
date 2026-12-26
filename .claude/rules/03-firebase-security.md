# 03 - Firebase Security Rules

- Firebase Realtime Database starts in **Locked Mode** (deny access by default).
- Never invent Firebase project IDs, API keys, service accounts, or administrator UIDs.
- Separate authentication (`auth != null`) from authorization (role, ownership, approval, license).
- Never rely on client-side checks or hidden UI as a security boundary.
- Protect administrator privileges strictly in Firebase Rules / trusted server workflows; users must never self-assign admin roles.
- Never permit clients to approve their own devices or modify their own license status/expiration.
- Enforce product-bound, device-bound, revisioned licensing using **server-authoritative timestamps** (never device clock alone).
- Validate every path, required field, data type, length, enum value, and timestamp on write.
- Enforce explicit SMS queue state transitions (`queued` → `processing` → `sent` | `failed` | `retry_pending`) and prevent clients from setting `sent`.
- Require Firebase `runTransaction` for atomic queue claiming with `claim_token`, `claimed_at`, and `processing_attempts`.
- Test both authorized and unauthorized paths (unauthenticated, cross-user read/write, self-approval, forged license, invalid state transition, concurrent claim).
- Never claim Firebase rules are deployed or verified without real deployment/emulator test evidence.
- Never commit `serviceAccount*.json`, `firebase-adminsdk*.json`, `.env`, or admin passwords.
