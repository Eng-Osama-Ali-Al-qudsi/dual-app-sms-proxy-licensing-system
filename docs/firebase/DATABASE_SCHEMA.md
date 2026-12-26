# Firebase Realtime Database Schema

> **Stage 4 Status:** Local schema and rules authored (`firebase/firebase_rtdb_rules.json`, `firebase/firebase_rtdb_seed.json`). Live project creation, seed import, and rules deployment remain **`BLOCKED`** pending user Firebase Console actions.

All timestamps are **UTC Unix epoch milliseconds** written with `ServerValue.TIMESTAMP` (`now` validated in rules).

---

## Collections Overview

1. `administrators/{uid}` — Trusted admin registry (server/Console-only writes).
2. `users/{uid}` — User profiles (non-privileged self-profile updates only).
3. `gateways/{gatewayId}` — Registered Android SMS Gateway hosts.
4. `gateway_phone_index/{phoneE164}` — Minimal lookup map enabling `connectByPhone` in `sms-client` without exposing the entire `gateways/` tree.
5. `device_requests/{requestId}` — Activation/approval requests (`pending` → `approved` | `rejected`).
6. `devices/{deviceId}` — Approved/revoked devices bound to owner, gateway, and license.
7. `licenses/{licenseId}` — Product- & device-bound licenses with monotonic `revision` (30-day trial, active, expired, suspended, revoked).
8. `sms_queue/{requestId}` — Outbound SMS request queue with atomic claiming fields and strict state machine.
9. `audit_logs/{logId}` — Append-only, privacy-safe operational audit log (admin read-only, rejects `message_body`).

---

## Detailed Field Schemas

### `administrators/{uid}`
| Field | Type | Constraints |
|---|---|---|
| `active` | boolean | Required |
| `role` | string | Required, must equal `'admin'` |
| `display_name` | string | Optional, 1–100 chars |
| `created_at` | number | Required, UTC epoch ms |

### `users/{uid}`
| Field | Type | Constraints |
|---|---|---|
| `uid` | string | Required, equals `$uid` |
| `display_name` | string | Optional, 1–100 chars |
| `locale` | string | Optional, `'ar'` or `'en'` |
| `role` | string | Required, `'user'` or `'gateway_operator'` (self-create forced to `'user'`, immutable by self) |
| `status` | string | Required, `'active'` or `'suspended'` (self-create forced to `'active'`, immutable by self) |
| `created_at` | number | Required, UTC epoch ms (`now` on create) |
| `updated_at` | number | Required, must equal `now` |

### `gateways/{gatewayId}`
Indexed on: `owner_uid`, `status`, `phone_e164`.
| Field | Type | Constraints |
|---|---|---|
| `gateway_id` | string | Required, equals `$gatewayId` |
| `owner_uid` | string | Required, 8–128 chars (admin-controlled) |
| `name` | string | Optional, 1–80 chars |
| `phone_e164` | string | Required, E.164 (`^\+[1-9][0-9]{6,14}$`) |
| `status` | string | Required, `'active' \| 'inactive' \| 'suspended'` |
| `online` | boolean | Optional (owner heartbeat updatable) |
| `last_heartbeat_at` | number | Optional, `<= now` |
| `max_sms_per_minute` | number | Required, `1..60` (rate limit ceiling) |
| `created_at` / `updated_at` | number | Required, `updated_at == now` |

### `gateway_phone_index/{phoneE164}`
Minimal public-to-authenticated lookup mapping normalized phone number → `gateway_id`. Prevents enumerating all gateways while supporting `connectByPhone`.

| Field | Type | Constraints |
|---|---|---|
| `gateway_id` | string | Required, must exist in `/gateways` |
| `active` | boolean | Required |
| `updated_at` | number | Required, equals `now` |

### `device_requests/{requestId}`
Indexed on: `user_id`, `gateway_id`, `status`, `requested_at`.
| Field | Type | Constraints |
|---|---|---|
| `request_id` | string | Required, equals `$requestId`, `^[A-Za-z0-9_-]{8,128}$` |
| `user_id` | string | Required, equals `auth.uid` on create |
| `device_id` | string | Required, `^[A-Za-z0-9_-]{8,128}$` |
| `gateway_id` | string | Required, gateway must be `'active'` |
| `product_id` | string | Required, 2–64 chars |
| `contact_phone` | string | Optional, E.164 |
| `activation_channel` | string | Optional, `'manual' \| 'phone' \| 'whatsapp'` |
| `device_label` | string | Optional, 1–80 chars |
| `status` | string | Required, `'pending'` on create; admin transitions to `'approved' \| 'rejected'` |
| `requested_at` | number | Required, equals `now` on create |
| `reviewed_by` / `reviewed_at` | string / number | Admin-only on decision (`reviewed_by == auth.uid`, `reviewed_at == now`) |
| `rejection_reason` | string | Optional, max 240 chars |

### `devices/{deviceId}`
Indexed on: `owner_uid`, `gateway_id`, `approval_status`, `license_id`.
| Field | Type | Constraints |
|---|---|---|
| `device_id` | string | Required, equals `$deviceId` |
| `owner_uid` | string | Required |
| `gateway_id` | string | Required, must exist in `/gateways` |
| `license_id` | string | Optional until licensed, must exist in `/licenses` |
| `device_label` | string | Optional, 1–80 chars |
| `approval_status` | string | Required, `'approved' \| 'rejected' \| 'revoked'` (admin-only write) |
| `approved_by` / `approved_at` | string / number | Active admin UID & UTC ms |
| `last_seen_at` | number | Optional (owner may update to `now` if approved) |
| `created_at` / `updated_at` | number | Required |

### `licenses/{licenseId}`
Indexed on: `user_id`, `device_id`, `product_id`, `status`, `expires_at`.
| Field | Type | Constraints |
|---|---|---|
| `license_id` | string | Required, equals `$licenseId` |
| `user_id` | string | Required |
| `device_id` | string | Required |
| `product_id` | string | Required, 2–64 chars |
| `status` | string | Required, `'trial' \| 'active' \| 'expired' \| 'suspended' \| 'revoked'` |
| `activated_at` | number | Required, UTC ms |
| `expires_at` | number | Required, must be `> activated_at` (30 days for trial policy) |
| `revision` | number | Required, starts at `1`, strictly increments `+1` per update |
| `updated_by` / `updated_at` | string / number | Active admin UID & `now` |

### `sms_queue/{requestId}`
Indexed on: `status`, `gateway_id`, `user_id`, `created_at`.
| Field | Type | Constraints |
|---|---|---|
| `request_id` | string | Required, immutable, equals `$requestId` |
| `user_id` | string | Required, immutable, equals `auth.uid` on create |
| `gateway_id` | string | Required, immutable, gateway must be `'active'` |
| `device_id` | string | Required, immutable, owner must match & `'approved'` & bound to `gateway_id` |
| `license_id` | string | Required, immutable, bound to `user_id` & `device_id`, `'trial' \| 'active'`, `expires_at > now` |
| `destination_phone` | string | Required, immutable, E.164 |
| `message_body` | string | Required, immutable, 1–1000 chars |
| `status` | string | Required, `'queued' \| 'processing' \| 'sent' \| 'failed' \| 'retry_pending'` |
| `claim_token` | string | Optional on create (forbidden), required on claim (8–128 chars) |
| `claimed_at` | number | Optional on create (forbidden), `now` on claim |
| `dispatch_started_at` | number | Forbidden on create/`queued`; set **once** to `now` strictly **before** invoking `SmsManager`. Blocks automatic `retry_pending` and re-claim unless `sent_intent_result == 'failed'` |
| `sent_intent_result` | string | Forbidden on create; `'ok'` (required for `sent`) or `'failed'` (required to retry after `dispatch_started_at`) |
| `sent_result_code` | number | Forbidden on create; Android `sentIntent` result code (required on proven failure retry) |
| `processing_attempts` | number | Required, `0` on create, `0..5`, increments `+1` per claim |
| `created_at` / `updated_at` | number | Required, `now` on create, `updated_at == now` on update |
| `sent_at` | number | Forbidden on create/`failed`/`retry_pending`, `now` on `'sent'` (requires `sent_intent_result == 'ok'`) |
| `failure_reason` | string | Forbidden on create, required on `'failed'`/`'retry_pending'`, 1–240 chars (`'dispatch_ambiguous_no_auto_retry'` for post-dispatch ambiguity/timeout) |

### `audit_logs/{logId}`
Indexed on: `actor_uid`, `event_type`, `created_at`.
Append-only (`update` and `delete` permanently denied). Rejects any field outside the strict schema (e.g., `message_body`, `destination_phone`, `password`).

---

## Retention & Privacy Policy (Recommended)
- `sms_queue` completed/failed payloads: purge or redact `message_body` after operational window (e.g., 30 days) via trusted server job / admin maintenance.
- `audit_logs`: retain metadata (no SMS bodies or full phone numbers) for compliance audit window (e.g., 90–365 days).
- Backups/exports must never be committed to Git.
