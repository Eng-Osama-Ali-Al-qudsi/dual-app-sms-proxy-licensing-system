# Android Kotlin Integration (`MethodChannel("com.sms_proxy/sms")`)

## Package Layout (`com.oqdigital.sms_proxy_app`)
```text
android/app/src/main/kotlin/com/oqdigital/sms_proxy_app/
  MainActivity.kt
  models/
    SmsDeliveryResult.kt
  platform/
    DispatchLedgerStore.kt
    PermissionHandler.kt
    SmsManagerHandler.kt
    SmsMethodChannel.kt
  receivers/
    BootCompletedReceiver.kt
    SmsDeliveryReceiver.kt
  services/
    SmsProcessingService.kt
```

## Exact MethodChannel Contract: `com.sms_proxy/sms`

### Dart → Kotlin Methods
| Method | Arguments | Return Value | Error Codes |
|---|---|---|---|
| `getPermissionStatus` | — | `{send_sms: bool, post_notifications: bool}` | — |
| `requestPermissions` | — | `{send_sms: bool, post_notifications: bool}` | — |
| `getSimState` | — | `'ready' \| 'absent' \| 'locked' \| 'not_ready' \| 'unknown'` | — |
| `isNetworkConnected` | — | `bool` | — |
| `startGatewayService` | — | `bool` | `permission_denied`, `service_error` |
| `stopGatewayService` | — | `bool` | `service_error` |
| `isGatewayServiceRunning` | — | `bool` | — |
| `sendSms` | `{request_id, claim_token, destination_phone, message_body}` | `{accepted: true, request_id, total_parts}` | `invalid_arguments`, `permission_denied`, `no_sim`, `sim_not_ready`, `duplicate_request`, `ledger_persist_failed`, `dispatch_ambiguous_no_auto_retry` |
| `getPendingDispatchResults` | — | `List<DispatchLedgerEntryMap>` | — |
| `getAllDispatchEntries` | — | `List<DispatchLedgerEntryMap>` | — |
| `reconcileInterruptedDispatches` | — | `int` (updated count) | — |
| `acknowledgeSyncedResult` | `{request_id}` | `bool` | `invalid_arguments` |

### Kotlin → Dart Callback
- `onDispatchResult(map)` — emitted from `SmsDeliveryReceiver` when `sentIntent` fires (and stored durably in `DispatchLedgerStore` even if Flutter engine is detached!).

## Crash-Safe Anti-Duplication Protocol
1. Dart validates license expiry (server time), network, `SEND_SMS` permission, SIM readiness, claim eligibility, and rate limit.
2. Dart calls `claimNextAtomic` (`runTransaction` in live Firebase).
3. Dart calls `recordDispatchStarted` → writes `dispatch_started_at: ServerValue.TIMESTAMP` in RTDB. **If this fails, Dart MUST abort without calling `sendSms`.**
4. Kotlin validates inputs, permission, SIM state, and ledger (`canAttemptSend(requestId)`).
5. Kotlin writes `request_id` (`state = dispatch_started`) to `SharedPreferences` using **synchronous `commit()`** (NOT async `apply()`) **before** calling `SmsManager`.
6. Kotlin calls `SmsManager.sendTextMessage` (or `sendMultipartTextMessage`) with explicit `FLAG_IMMUTABLE` `sentIntent` targeting `SmsDeliveryReceiver`.
7. **Status semantics:** `sent_ok` is set **only** when `sentIntent` returns `Activity.RESULT_OK` (radio accepted). It does **NOT** prove delivery to the recipient handset.
8. If an exception happens after starting handoff, or if the device reboots while stuck in `dispatch_started`, the entry becomes `ambiguous_no_auto_retry` → mapped to RTDB `status: 'failed'`, `failure_reason: 'dispatch_ambiguous_no_auto_retry'`. **Automatic resend is blocked.**
9. Retry is allowed **only** when `sentIntent` explicitly returns a failure code (and all multipart segments fail with zero parts accepted).

## Privacy
- `DispatchLedgerStore` NEVER persists `message_body` or destination phone numbers.
- Kotlin never logs SMS contents or full phone numbers.
