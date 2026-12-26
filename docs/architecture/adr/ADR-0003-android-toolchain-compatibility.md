# ADR-0003: Android Toolchain Compatibility and Preserved Identity

- **Status:** Accepted (Updated in Stage 5 Local Scope)
- **Date:** 2026-12-26
- **Stage:** Stage 2 / Stage 5 (Local)

## Context
Stage 1 verified Flutter `3.47.2` defaults (`compileSdk = 36`, Gradle `9.3.1`, AGP `9.1.0`, Kotlin `2.4.0`). Prior to Stage 5, an external update bumped Gradle to `9.5.0` and AGP to `9.1.1`, and `android-37.0` platform SDK was installed locally. The user explicitly required **`compileSdk = 37`** and verification with Gradle `9.5.0` / AGP `9.1.1`.

## Evidence
- Android SDK platform installed: `android-37.0` (`C:\Users\MC\AppData\Local\Android\Sdk\platforms\android-37.0`)
- Gradle Wrapper: `9.5.0` (`gradle-9.5.0-all.zip`)
- Android Gradle Plugin (AGP): `9.1.1`
- Kotlin Gradle Plugin: `2.4.0`
- Java bytecode target & `JAVA_HOME`: `17` (`17.0.9` LTS) — Android Studio JBR `21.0.10` used for IDE only
- `minSdk`: `flutter.minSdkVersion` (`24`)
- `targetSdk`: `flutter.targetSdkVersion` (`36`) — kept at Flutter default while `compileSdk = 37` is verified cleanly
- `ndkVersion`: `flutter.ndkVersion` (`28.2.13676358`)

## Decision
1. Set **`compileSdk = 37`** explicitly in `sms_proxy_app/android/app/build.gradle.kts`.
2. Keep Gradle **`9.5.0`**, AGP **`9.1.1`**, Kotlin **`2.4.0`**, and Java bytecode target **`17`**, verified via actual `flutter build apk --debug`.
3. Preserve Android identity verbatim: `namespace = "com.oqdigital.sms_proxy_app"` and `applicationId = "com.oqdigital.sms_proxy_app"`.
4. Retain `android.newDsl=false` and `android.builtInKotlin=false` until Stage 4/5 Firebase plugins are added and verified.
5. Never use Android `dataSync` foreground service type (see [ADR-0005](ADR-0005-foreground-service-special-use.md)).

## Consequences
- Access to Android 37 compile-time APIs while keeping runtime behavior aligned with Flutter 3.47.2 defaults (`targetSdk = 36`).
- Any Firebase plugin added when Stage 4 is unblocked must be build-verified against Gradle `9.5.0` / AGP `9.1.1` / `compileSdk = 37`.
