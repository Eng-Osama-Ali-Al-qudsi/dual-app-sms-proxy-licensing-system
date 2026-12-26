---
name: android-sms
description: Implement and verify Android native Kotlin SMS integration through MethodChannel("com.sms_proxy/sms"), runtime permissions, rate limiting, safe background execution, and delivery reporting.
---

# Android SMS & Kotlin Integration

## When to Use
Use in Stage 5 and beyond when implementing or modifying Kotlin files, `AndroidManifest.xml`, runtime SMS permissions, `SmsManager` dispatch, delivery receivers, or background processing inside `sms_proxy_app/android/`.

## Execution Steps
1. Read `.claude/rules/04-android-sms.md`, `.claude/rules/06-sms-safety.md`, `.claude/rules/11-privacy.md`, and `docs/architecture/adr/ADR-0003-android-toolchain-compatibility.md`.
2. Verify existing Android identity (`applicationId` / `namespace` = `com.oqdigital.sms_proxy_app`) and never modify it.
3. Keep native code organized cleanly under `android/app/src/main/kotlin/com/oqdigital/sms_proxy_app/`:
   `MainActivity.kt`, `platform/SmsMethodChannel.kt`, `platform/SmsManagerHandler.kt`, `platform/PermissionHandler.kt`, `services/SmsProcessingService.kt`, `receivers/SmsDeliveryReceiver.kt`, `models/SmsDeliveryResult.kt`.
4. Bind the exact channel name: `com.sms_proxy/sms`.
5. Validate every incoming argument (non-empty destination E.164 number, bounded message body, valid `request_id`, active claim/authorization token) and return structured error codes.
6. Check runtime SMS permissions explicitly before any send attempt; never send silently or intercept incoming SMS.
7. Apply rate limiting and audit logging (without logging message bodies or full phone numbers).
8. Design background work using Android-compliant mechanisms (e.g., `WorkManager`) compatible with Android 14–16. **NEVER declare `dataSync` foreground service type.**
9. Map `SmsManager` sent/delivery callbacks back to Flutter honestly (do not claim exactly-once delivery across process death).

## Success Criteria
- Exact `MethodChannel("com.sms_proxy/sms")` contract implemented and documented in `docs/android/KOTLIN_INTEGRATION.md`.
- Zero `dataSync` foreground service declarations and zero unnecessary permissions in `AndroidManifest.xml`.
- Permission denials, invalid arguments, and radio/carrier failures map cleanly to Dart `PlatformFailure`.
- Debug APK builds cleanly with Java 17 / Gradle 9.3.1 / AGP 9.1.0 / Kotlin 2.4.0.

## Failure Criteria
- Using `dataSync` foreground service type or bypassing Android 15/16 background restrictions.
- Intercepting incoming SMS, hiding the app, or sending SMS without explicit authorized request & granted permission.
- Logging SMS contents or full recipient numbers in Logcat.
- Claiming real SMS send/receive works without testing on a physical device with user approval.

## Verification Tests
- Kotlin unit tests for argument validation, rate limiting, and `SmsDeliveryResult` mapping.
- Android Gradle build verification (`flutter build apk --debug`).
- Dart tests mocking `MethodChannel("com.sms_proxy/sms")` for success, permission denied, invalid args, and timeout/error responses.
- Physical-device SIM send/receive, process kill, reboot, and network-loss tests (**must remain `BLOCKED` until user approval and execution**).

## Handoff Report
Include Kotlin/Manifest files created or modified, declared permissions with justification, background execution design, build/test results, physical-device `BLOCKED` checklist, and privacy/rate-limit confirmation.
