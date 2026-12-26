# ADR-0005: Foreground Service Type (`specialUse`) and WorkManager Decision

- **Status:** Accepted
- **Date:** 2026-12-26
- **Stage:** Stage 5 — SMS Proxy Application (Local Components)

## Context
`sms_proxy_app` operates as an authorized, user-visible Android SMS Gateway listening for outbound SMS requests and dispatching them via the handset SIM (`SmsManager`). Android 14–16 impose strict foreground service type declarations, and Android 15+ enforces strict runtime time limits on `dataSync`. Project rules (`CLAUDE.md`, `04-android-sms.md`, `06-sms-safety.md`) strictly forbid using `dataSync`.

## Alternatives Evaluated
1. **`dataSync`:** **REJECTED** — Explicitly prohibited by project rules and subject to Android 15/16 time limits that terminate long-running gateway listeners.
2. **`connectedDevice` / `remoteMessaging` / `shortService`:** **REJECTED** — `connectedDevice` requires Bluetooth/USB/Wi-Fi hardware interaction; `shortService` expires after ~3 minutes; `remoteMessaging` is designed for messaging relays with specific Play policy expectations not matching SIM hardware gateways.
3. **`specialUse` with `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`:** **SELECTED** — Allows a transparent, persistent foreground notification explicitly representing an authorized user-controlled SMS Gateway service while honoring Android 14–16 declarations and runtime `POST_NOTIFICATIONS` / `SEND_SMS` permissions.
4. **`WorkManager`:** **NOT ADDED in Stage 5 local scope** — There is no periodic/deferred batch SMS requirement (and auto-retrying SMS silently in the background risks duplicate sends). Real-time listening uses the explicit user-started `specialUse` Foreground Service, while reboot handling (`BootCompletedReceiver`) strictly marks any interrupted `DISPATCH_STARTED` entries as `failed` (`dispatch_ambiguous_no_auto_retry`) without sending SMS silently.

## Decision
1. Declare `android.permission.FOREGROUND_SERVICE` and `android.permission.FOREGROUND_SERVICE_SPECIAL_USE`.
2. Declare `.services.SmsProcessingService` with:
   - `android:exported="false"`
   - `android:foregroundServiceType="specialUse"`
   - `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="Authorized user-controlled SMS gateway processing approved outbound requests through the device SIM with persistent status notification and explicit stop action." />`
3. Never auto-start SMS sending on `BOOT_COMPLETED` and never use `dataSync`.
4. Do NOT add `WorkManager` dependency unless a later stage introduces a concrete, safe, non-duplicate background reconciliation task (e.g., uploading pending `audit_logs` or `sentIntent` status updates when connectivity returns).

## Consequences
- Compliant with Android 14–16 foreground service rules and project `no dataSync` policy.
- Clear user visibility (persistent notification with Stop action).
- Google Play distribution (if ever submitted) would require justifying the `specialUse` subtype during app review; acceptable for enterprise/coursework distribution.
