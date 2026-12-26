# 06 - SMS Safety & Delivery Semantics

- **Never intercept, read, or collect incoming SMS messages.**
- **Never send SMS silently without an explicit, authenticated, authorized request** linked to a valid `request_id`, approved device, and active license.
- **Never enable bulk/spam messaging campaigns** or bypass carrier rate limits.
- Enforce explicit **rate limiting** (per gateway/device and time window) before handing any message to Android `SmsManager`.
- Maintain **audit logs** for send attempts, state transitions, permission denials, and failures (without logging message body or full phone numbers).
- Validate runtime SMS permissions strictly before sending; surface permission status clearly in the UI.
- **Never hide the application** or evade Android background/permission policies.
- **Never use Android `dataSync` foreground service type**; use compliant mechanisms (e.g., WorkManager) matching Android 14–16 restrictions.
- **Delivery guarantee honesty:** Never claim exactly-once SMS delivery. Because a crash after `SmsManager` handoff and before Firebase status commit creates an ambiguous outcome, implement `claim_token`, `claimed_at`, `processing_attempts`, idempotency keys, and documented reconciliation/recovery steps.
- Never report a message as `sent` until the proxy confirms the native send result callback.
- Real SMS send/receive tests on physical devices remain `BLOCKED` until user approval and execution.
