# Android SMS Permissions

`sms_proxy_app` follows strict least-privilege permissions inside [AndroidManifest.xml](../../sms_proxy_app/android/app/src/main/AndroidManifest.xml).

| Permission | Justification | Runtime Prompt? |
|---|---|---|
| `INTERNET` | Firebase Auth / RTDB communication (Stages 4–5) | No (normal) |
| `ACCESS_NETWORK_STATE` | Detect offline state before claiming/sending SMS | No (normal) |
| `SEND_SMS` | Dispatch explicitly authorized outbound SMS via `SmsManager` | **Yes** |
| `FOREGROUND_SERVICE` | Run user-visible gateway foreground service | No (normal) |
| `FOREGROUND_SERVICE_SPECIAL_USE` | Android 14+ requirement for `specialUse` FGS type | No (normal) |
| `POST_NOTIFICATIONS` | Android 13+ persistent notification showing active gateway + Stop action | **Yes** (API 33+) |
| `RECEIVE_BOOT_COMPLETED` | Reconcile interrupted local dispatch entries to `ambiguous_no_auto_retry` after reboot (never auto-sends SMS) | No (normal) |

## Explicitly Excluded Permissions
- **`RECEIVE_SMS` / `READ_SMS`:** NOT declared. The app never intercepts or reads incoming/private SMS messages.
- **`READ_PHONE_STATE`:** NOT declared. Basic SIM presence/readiness uses `TelephonyManager.simState` without requesting extra phone-state permissions.
- **`dataSync` foreground service type:** NEVER used (see [ADR-0005](../architecture/adr/ADR-0005-foreground-service-special-use.md)).

## Telephony Feature Declaration
`<uses-feature android:name="android.hardware.telephony" android:required="false" />` allows installation on test devices without a SIM slot and cleanly surfaces `no_sim` instead of failing install.
