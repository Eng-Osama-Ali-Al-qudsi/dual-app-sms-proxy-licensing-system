# 04 - Android SMS and Kotlin Rules

- Preserve Android identity verbatim: `applicationId` and `namespace` = `com.oqdigital.sms_proxy_app` (see ADR-0003).
- Keep the MethodChannel name exactly: `com.sms_proxy/sms`.
- Implement native SMS operations in Kotlin under `android/app/src/main/kotlin/com/oqdigital/sms_proxy_app/`.
- Maintain bytecode target Java 17 (`sourceCompatibility`, `targetCompatibility`, `jvmTarget = 17`) and verify Gradle/AGP/Kotlin compatibility against Flutter `DependencyVersionChecker` before locking plugins.
- Do NOT use `dataSync` as an Android foreground service type in any stage.
- Validate every native method argument and handle permission denial and `PlatformException` safely.
- Do not send SMS without an explicitly authorized request, runtime permission grant, rate limiting, and audit logging.
- Never intercept incoming SMS, harvest private messages, or run unauthorized bulk campaigns.
- Never commit keystores or signing credentials; follow `ADR-0004` (`key.properties` ignored by Git).
- Do not assume background execution is unrestricted on Android 14–16.
- Test on a real Android device before declaring real SMS functionality verified; physical device tests remain `BLOCKED` until user approval and execution.
