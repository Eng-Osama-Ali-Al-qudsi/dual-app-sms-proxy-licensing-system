# Background Execution & Reboot Recovery

See [ADR-0005](../architecture/adr/ADR-0005-foreground-service-special-use.md) for the full rationale.

## Foreground Service (`SmsProcessingService`)
- Type: **`specialUse`** with documented `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`.
- **NEVER uses `dataSync`.**
- Starts only via explicit user/app action after `SEND_SMS` permission is granted.
- Displays an ongoing low-importance notification (`SMS Proxy Gateway Active`) with an explicit **Stop** button (`ACTION_STOP`).
- Does **not** call `SmsManager` silently on its own.

## Reboot Recovery (`BootCompletedReceiver`)
- Subscribes to `android.intent.action.BOOT_COMPLETED`.
- Runs `DispatchLedgerStore.markAllStartedAsAmbiguous()` synchronously to transition any interrupted `dispatch_started` record into `ambiguous_no_auto_retry`.
- **Does NOT silently restart SMS sending** after a device reboot.

## WorkManager Decision
- Not added in Stage 5 local scope because real-time gateway listening requires a user-visible `specialUse` foreground service, and silent periodic SMS retries would increase duplicate-send risk.
- Re-evaluate `WorkManager` only if a later stage requires deferred, idempotent upload of non-SMS metadata (e.g., pending `audit_logs` sync).

## Known Android 14–16 Limitations
- Battery optimization / OEM background killers (e.g., Samsung One UI on `SM-S918U`) may suspend the app until the user exempts battery restrictions or keeps the gateway service active.
- Real-device lifecycle, reboot, and carrier-dispatch verification remains **`BLOCKED`** until Stage 4 completes and the user provides an approved test number.
