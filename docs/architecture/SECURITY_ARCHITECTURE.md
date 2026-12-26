# Security Architecture

> **Stage 2 Status:** Foundational security controls (no hardcoded secrets, safe redacting logger, strict analyzer rules, documented signing & boundary controls) are implemented. Firebase Authentication, RTDB Security Rules, licensing enforcement, and Android SMS permissions are scheduled for Stages 4–6.

## 1. Security Principles

1. **Zero Hardcoded Secrets:** No passwords, API keys, service account private keys, keystores, or signing passwords in source control.
2. **Defense in Depth:** Client-side validators (`Validators`) and hidden UI never substitute for server-side Firebase Security Rules.
3. **Least Privilege & Deny by Default:** Firebase RTDB starts in Locked Mode (Stage 4); every path explicitly validates authentication, role, and ownership.
4. **No Self-Approval / No Privilege Escalation:** Clients cannot approve their own devices, alter license status, or grant administrator privileges.
5. **Atomic Processing:** SMS queue claiming must use Firebase `runTransaction` with `claim_token` and `claimed_at` (Stage 5).
6. **Data Minimization & Privacy:** Diagnostic logs pass through `SensitiveDataRedactor` to mask phones (`****4567`), emails (`a***@domain`), bearer tokens, passwords, OTPs, and SMS bodies (`[REDACTED]`).
7. **Server-Authoritative Time:** License validity and expiration (30-day trial, active, expired, suspended, revoked) must not rely on device clock alone.
8. **Android Platform Compliance:**
   - Exact `MethodChannel`: `com.sms_proxy/sms` (Stage 5).
   - Never use `dataSync` foreground service type.
   - No silent/unauthorized SMS sending, no incoming SMS interception, no bulk spam campaigns.
   - Rate limiting and audit logging required before live dispatch.

## 2. Trust Boundaries

| Boundary | Controls |
|---|---|
| `sms-client` → Firebase | Email/Password Auth, RTDB Rules ownership check, device approval check, active license check |
| `sms_proxy_app` → Firebase | Authenticated gateway/admin identity, transactional queue claiming, strict state transition rules |
| Flutter Dart → Kotlin Native | Strict argument validation on `MethodChannel("com.sms_proxy/sms")`, explicit runtime permission checks |
| Source Repo → Release Artifact | `.gitignore` secret exclusion, external `key.properties` / CI secrets for release signing (see [ADR-0004](adr/ADR-0004-release-signing-strategy.md)) |

## 3. Sensitive Data Handling Policy

- **Never logged:** passwords, auth tokens, bearer headers, API keys, private keys, `message_body`, OTP codes.
- **Masked when needed:** phone numbers (last 4 digits only), email addresses (first char + domain).
- **Stored in UTC:** all domain/event timestamps (`Clock.nowUtc()`).
- **Excluded by `.gitignore`:** `.env`, `.env.*`, `serviceAccount*.json`, `firebase-adminsdk*.json`, `*.jks`, `*.keystore`, `key.properties`.
- **Stage 4 Pending Decision:** Explicit Git tracking policy for `google-services.json` and `firebase_options.dart`.

## 4. Known Security Gaps Until Later Stages

| Gap | Target Stage | Mitigation Plan |
|---|---|---|
| Release build uses debug signing config | Stage 8 (docs in ADR-0004) | Configure external `key.properties` + secure keystore backup |
| No Firebase Auth or RTDB Rules yet | Stage 4 | Implement & unit-test deny-by-default rules |
| No server-side license enforcement yet | Stage 6 | Enforce revisioned licenses + server timestamps |
| No Android SMS permission & rate-limit layer yet | Stage 5 | Implement Kotlin handler + explicit runtime permissions + throttling |
