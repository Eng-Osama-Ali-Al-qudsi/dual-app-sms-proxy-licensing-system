# Firebase Security Rules Analysis

**Rules File:** [firebase_rtdb_rules.json](../../firebase/firebase_rtdb_rules.json)  
**Test Suite:** [database.rules.test.mjs](../../firebase/database.rules.test.mjs)  
**Live Deployment Status:** `BLOCKED` (requires user Firebase project + Console/CLI access)  
**Emulator Test Status:** `PASS` (`9/9` passed on `demo-sms-proxy`, `firebase-database-emulator-v4.11.2.jar`)

---

## 1. Security Guarantees Enforced

| Threat | Mitigation in Rules |
|---|---|
| Unauthenticated data exposure | Root `.read: false`, `.write: false` (Locked Mode / Deny by default) |
| Privilege escalation to Admin | `administrators/**` has `.write: false` everywhere; managed only via Console/Admin SDK |
| Role spoofing in `users/` | Self-create forced to `role: 'user'`, `status: 'active'`; both immutable by self |
| Enumerating all gateways | `gateways/` listing is admin-only; `connectByPhone` uses single-key `gateway_phone_index/$phoneKey` (root `.read: false`) |
| Device self-approval | `device_requests` creation forced to `status: 'pending'` with no reviewer fields; only active admin can approve/reject; `devices` approval/revocation is admin-only |
| License tampering / clock spoof | `licenses/` is admin-write-only; monotonic `revision` (`+1`); `sms_queue` creation checks `expires_at > now` (server time!) |
| Unauthorized SMS spoofing | `sms_queue` create validates active gateway, approved device bound to caller & gateway, and active non-expired license bound to caller & device |
| Client forging `sent` status | Clients cannot update `sms_queue`; only assigned gateway owner or active admin can transition statuses |
| Concurrent double-processing | `queued`/`retry_pending` → `processing` requires `claim_token`, `claimed_at == now`, `processing_attempts + 1`; `sent`/`failed` require matching `claim_token` |
| Duplicate SMS after crash post-handoff | Before calling `SmsManager`, proxy persists `request_id` locally and records `dispatch_started_at == now` in RTDB (abort if write fails). Once `dispatch_started_at` exists, rules **block** `retry_pending` and automatic re-claim **unless** `sent_intent_result == 'failed'` with numeric `sent_result_code` |
| Stale claim deadlock vs ambiguity | If `dispatch_started_at` does NOT exist, stale lease (`> 120000 ms`) moves `processing` → `retry_pending`. If `dispatch_started_at` EXISTS, stale lease may only move `processing` → `failed` with `failure_reason == 'dispatch_ambiguous_no_auto_retry'` |
| Dishonest `sent` status | `processing` → `sent` requires `dispatch_started_at` already recorded and `sent_intent_result == 'ok'` (confirms radio handoff via `sentIntent`, NOT recipient delivery) |
| Attempt counter reset | `sent`, `failed`, `retry_pending` enforce `newData.processing_attempts == data.processing_attempts` |
| Request tampering after queue | `request_id`, `user_id`, `gateway_id`, `device_id`, `license_id`, `destination_phone`, `message_body`, `created_at` are immutable on update |
| Audit log tampering / PII leak | `audit_logs` is append-only (no update/delete), admin read-only, `$other: { ".validate": false }` blocks `message_body` and unknown keys |
| Schema injection | Every collection defines `"$other": { ".validate": false }` |

---

## 2. Known Trade-Offs & Limitations

1. **Phone-index probing (`gateway_phone_index`):** Any authenticated user can query a specific E.164 phone key to check if it maps to a gateway (required for `connectByPhone`). Rate-limiting/App Check should be considered for production hardening.
2. **No Firebase Cloud Functions yet:** Complex operations like automated 30-day license expiry flips (`trial`/`active` → `expired`) or SMS body retention cleanup currently rely on rules-time `expires_at > now` checks + admin workflows.
3. **Device heartbeat vs `sms_queue` concurrency:** Two devices running under the same `owner_uid` rely on `runTransaction` + `claim_token` to prevent race conditions.
4. **Emulator vs Live Verification:** All 9 rules test groups now **PASS** on the local Firebase RTDB Emulator (`demo-sms-proxy`), including `dispatch_started_at`, `dispatch_ambiguous_no_auto_retry`, and proven `sentIntent` failure retry guards. Live project deployment remains `BLOCKED` pending user Firebase Console actions.

---

## 3. Emulator Verification Matrix (Executed on `demo-sms-proxy`)

| Test Case | Expected | Status |
|---|---|---|
| Unauthenticated read root & `sms_queue` | DENY | `PASS` |
| Client self-assign admin in `administrators/` | DENY | `PASS` |
| Client create `device_request` (`pending`) | ALLOW | `PASS` |
| Client approve own `device_request` | DENY | `PASS` |
| Admin approve `device_request` | ALLOW | `PASS` |
| Client extend/modify own license | DENY | `PASS` |
| Authorized client queue SMS | ALLOW | `PASS` |
| Cross-user read `sms_queue` item | DENY | `PASS` |
| Client forge `status: 'sent'` | DENY | `PASS` |
| Gateway owner atomic claim (`queued` → `processing` → `dispatch_started_at` → `sent`) | ALLOW (jump before `dispatch_started_at` & unverified `retry_pending` DENIED) | `PASS` |
| Stale `dispatch_started_at` → `retry_pending` denied; `failed` (`dispatch_ambiguous_no_auto_retry`) allowed; proven `sentIntent` failure retry allowed; forced bad re-claim denied | ENFORCED | `PASS` |
| Expired license queue SMS | DENY | `PASS` |
| `audit_logs` rejects `message_body`, update, and client read | DENY | `PASS` |
