# 11 - Privacy & Data Protection Rules

- Apply strict **data minimization**: collect, transmit, store, and display only the fields required for the authorized workflow.
- **Never log sensitive data:** passwords, auth/refresh tokens, bearer headers, API keys, private keys, OTP codes, `message_body` / SMS content, or full destination/gateway phone numbers.
- Route all structured diagnostic logging through `SafeAppLogger` and `SensitiveDataRedactor` (phone numbers masked to last 4 digits `****XXXX`, emails masked to `a***@domain`, forbidden keys replaced with `[REDACTED]`).
- Never display sensitive fields (tokens, raw credentials, unnecessary full phone numbers, other users' messages) on screen without clear functional authorization.
- Store all event timestamps in **UTC**; apply server-authoritative timestamps for security-critical decisions.
- Never store or export SMS message bodies in crash reports, analytics, or local plaintext logs.
- Enforce strict tenant/user isolation so clients can only access their own requests, devices, and authorized gateway metadata.
- Never ask users to paste passwords, private keys, or personal verification secrets into AI chat sessions.
- Document data retention expectations for `sms_queue` and `audit_logs` in Stage 4 (`docs/firebase/DATABASE_SCHEMA.md`).
