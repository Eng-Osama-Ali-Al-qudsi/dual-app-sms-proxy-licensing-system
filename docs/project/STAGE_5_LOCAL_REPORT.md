# Stage 5 Local Implementation Report — SMS Proxy Application

**Date (UTC):** 2026-12-26  
**Stage:** 5 — SMS Proxy Application *(Local Scope Only — Option B)*  
**Status:** `BLOCKED` *(Approval Decision: **`LOCAL_APPROVED`** — local components approved 2026-12-26; stage remains incomplete until Stage 4 live Firebase integration & real-device SMS test pass)*  
**Stage 4 Status:** Remains **`BLOCKED`** *(live project, Auth, Admin UID, seed import, live deploy, `google-services.json` — local emulator rules suite now **PASS 9/9**)*  
**Preserved Android Identity:** `com.oqdigital.sms_proxy_app` (unchanged)  
**Git Commit:** Not executed (awaiting user permission)  
**Stage 6:** Not started

---

## 1. Review Closure Summary (4 Requested Items)

### 1) Real Firebase RTDB Emulator Test (`demo-sms-proxy`) — **PASS (`9/9`)**
- Installed devDependencies locally inside `firebase/` only (`@firebase/rules-unit-testing`, `firebase`, `firebase-tools ^14.0.0`) — zero global installs, zero system setting changes.
- Executed `npm run test:rules` (`firebase emulators:exec --project demo-sms-proxy --only database "node database.rules.test.mjs"`):
  - `PASS: unauthenticated cannot read root or sms_queue`
  - `PASS: client cannot self-assign admin role`
  - `PASS: client cannot approve own device request`
  - `PASS: client cannot modify license status or expiration`
  - `PASS: authorized client can queue SMS; cannot forge sent; other user cannot read`
  - `PASS: gateway owner atomically claims queued -> processing -> dispatch_started_at -> sent`
  - `PASS: dispatch_started_at blocks stale retry_pending, allows ambiguous failed, and permits retry only on proven sentIntent failure`
  - `PASS: expired license blocks creating new SMS request`
  - `PASS: audit_logs are append-only and reject message_body PII`
- Exit code: **`0`**.
- Tooling notes (no system settings changed):
  - `firebase-tools` warned: Java `< 21` support will be dropped in `firebase-tools@15` (currently using `JAVA_HOME` JDK `17.0.9`; Android Studio JBR `21.0.10` exists separately if you choose to upgrade later).
  - `npm install` reported `28 vulnerabilities (16 moderate, 11 high, 1 critical)` inside `firebase/node_modules/` devDependencies (gitignored; never bundled in Android APKs).

### 2) Long Arabic Multipart SMS (`divideMessage` + `sendMultipartTextMessage`) — **Verified & Tested**
- Confirmed in `SmsManagerHandler.kt`:
  - Calls `smsManager.divideMessage(messageBody)` (handles long Arabic UCS-2 segmentation).
  - Uses `smsManager.sendMultipartTextMessage(...)` whenever `parts.size > 1`, attaching an explicit `FLAG_IMMUTABLE` `sentIntent` per part with unique `part_index` and `total_parts`.
- Extracted pure-Kotlin reducer `MultipartDispatchTracker.kt` (used directly by `DispatchLedgerStore.kt`):
  - Status becomes `sent_ok` **ONLY** when `okParts >= totalParts` (all parts return `Activity.RESULT_OK`).
  - Partial failure in **either order** (`OK → FAIL` or `FAIL → OK`) becomes `ambiguous_no_auto_retry` (`dispatch_ambiguous_no_auto_retry`) — **never auto-retried**.
  - Confirmed failure (`send_failed_confirmed`) occurs **only** when all parts fail and zero parts succeeded.
  - Duplicate part callbacks are ignored idempotently.
- Verified with **5 real Kotlin JUnit tests** (`MultipartDispatchTrackerTest.kt`, `BUILD SUCCESSFUL`) AND a new **Dart unit test** (`long Arabic multipart message never marks sent prematurely and blocks auto-retry on partial failure`).

### 3) Can `SmsDiagnosticsScreen` Send Real SMS? — **NO**
- Verified via repo-wide search across `sms_diagnostics_screen.dart` and `sms_delivery_providers.dart`:
  - **Zero** calls to `sendSms(...)` (only reads `sendSmsGranted` permission boolean).
  - No destination phone input, no message body input, and no send button exist on that screen.
  - Only allows: requesting permissions, inspecting SIM/connectivity, toggling `specialUse` FGS, refreshing, and reconciling interrupted local ledger entries.

### 4) Kotlin Test Coverage (Honest Breakdown)
- **Covered by real JVM JUnit tests (5/5 PASS):**
  - `MultipartDispatchTracker.kt` (`MultipartDispatchTrackerTest.kt`: all-ok, `OK→FAIL`, `FAIL→OK`, all-fail, duplicate callback idempotency).
- **NOT yet covered by automated Kotlin/instrumentation tests (recorded in Risks as R-19):**
  - `DispatchLedgerStore.kt` (`SharedPreferences.commit()` persistence & `markAllStartedAsAmbiguous()`).
  - `SmsManagerHandler.kt` (actual `divideMessage`, `sendTextMessage`, `sendMultipartTextMessage`, `SecurityException`, SIM state checks).
  - `PermissionHandler.kt`, `SmsMethodChannel.kt`, `SmsProcessingService.kt` (`specialUse` FGS), `SmsDeliveryReceiver.kt`, `BootCompletedReceiver.kt`, `MainActivity.kt`.
  - These require Robolectric or Android instrumentation/physical-device tests (real SMS & reboot remain `BLOCKED` pending user test number & approval).

---

## 2. Files Created & Modified

### Created (Stage 5 Local + Review Closure)
- **Kotlin Native (`sms_proxy_app/android/app/src/main/kotlin/com/oqdigital/sms_proxy_app/`):**
  - `models/SmsDeliveryResult.kt`
  - `platform/DispatchLedgerStore.kt`
  - `platform/MultipartDispatchTracker.kt` *(new in review closure)*
  - `platform/PermissionHandler.kt`
  - `platform/SmsManagerHandler.kt`
  - `platform/SmsMethodChannel.kt`
  - `services/SmsProcessingService.kt`
  - `receivers/SmsDeliveryReceiver.kt`
  - `receivers/BootCompletedReceiver.kt`
- **Kotlin Unit Tests (`sms_proxy_app/android/app/src/test/kotlin/com/oqdigital/sms_proxy_app/`):**
  - `platform/MultipartDispatchTrackerTest.kt` *(new in review closure)*
- **Dart Core / Features (`sms_proxy_app/lib/src/`):**
  - `core/platform/sms_platform_contract.dart`
  - `core/platform/method_channel_sms_client.dart`
  - `features/sms_queue/domain/entities/sms_queue_item.dart`
  - `features/sms_queue/domain/repositories/sms_queue_repository.dart`
  - `features/sms_queue/domain/repositories/local_dispatch_ledger_repository.dart`
  - `features/sms_queue/domain/services/sms_queue_transition_policy.dart`
  - `features/sms_queue/domain/usecases/dispatch_queue_item_usecase.dart`
  - `features/sms_queue/data/repositories/platform_dispatch_ledger_repository.dart`
  - `features/sms_delivery/domain/repositories/sms_delivery_repository.dart`
  - `features/sms_delivery/domain/services/sms_rate_limiter.dart`
  - `features/sms_delivery/data/repositories/native_sms_delivery_repository.dart`
  - `features/sms_delivery/presentation/providers/sms_delivery_providers.dart`
  - `features/sms_delivery/presentation/screens/sms_diagnostics_screen.dart`
- **Flutter Tests (`sms_proxy_app/test/`):**
  - `unit/sms_queue_dispatch_test.dart` *(updated with Arabic multipart test)*
  - `unit/method_channel_sms_client_test.dart`
  - `widget/sms_diagnostics_screen_test.dart`
- **Docs & ADRs:**
  - `docs/architecture/adr/ADR-0005-foreground-service-special-use.md`
  - `docs/android/SMS_PERMISSIONS.md`
  - `docs/android/KOTLIN_INTEGRATION.md`
  - `docs/android/BACKGROUND_EXECUTION.md`
  - `docs/project/STAGE_5_LOCAL_REPORT.md`

### Modified
- `firebase/firebase_rtdb_rules.json`
- `firebase/database.rules.test.mjs` (`demo-sms-proxy` + anti-duplication tests)
- `firebase/package.json` (added local `firebase-tools ^14.0.0` devDep) & `firebase/package-lock.json` (generated by `npm install`)
- `docs/firebase/DATABASE_SCHEMA.md` & `docs/firebase/SECURITY_RULES.md`
- `docs/architecture/adr/ADR-0003-android-toolchain-compatibility.md`
- `sms_proxy_app/android/app/build.gradle.kts` (`compileSdk = 37`, `testImplementation("junit:junit:4.13.2")`)
- `sms_proxy_app/android/app/src/main/AndroidManifest.xml`
- `sms_proxy_app/android/app/src/main/kotlin/com/oqdigital/sms_proxy_app/MainActivity.kt`
- `sms_proxy_app/lib/src/app/localization/app_localizations.dart`
- `sms_proxy_app/lib/src/app/router/app_routes.dart` & `app_router.dart`
- `sms_proxy_app/lib/src/features/dashboard/presentation/screens/foundation_home_screen.dart`
- `docs/project/STAGE_TRACKER.md`

---

## 3. Actual Verification Results

| Check / Command | Exit Code | Result |
|---|---|---|
| `npm run test:rules` (Firebase RTDB Emulator, `demo-sms-proxy`) | `0` | **PASS** (`9 / 9` test groups passed) |
| `.\gradlew.bat :app:testDebugUnitTest` (`MultipartDispatchTrackerTest`) | `0` | **PASS** (`5 / 5` tests passed, 0 failures, 0 errors, `0.043s`) |
| `flutter test` (`sms_proxy_app`) | `0` | **PASS** (`31 / 31` tests passed) |
| `dart format --output=none --set-exit-if-changed .` | `0` | **PASS** (`46 files, 0 changed` before multipart test edit; edited file formatted cleanly afterward) |
| `flutter analyze` | `1` | **0 errors, 0 warnings, 18 `info` deprecation notices** (`package:flutter/material.dart` → `material_ui` in Flutter `3.47.x`) |
| `flutter build apk --debug` (`compileSdk = 37`, Gradle `9.5.0`, AGP `9.1.1`, incl. `MultipartDispatchTracker.kt`) | `0` | **PASS** (`app-debug.apk`, `28.7s`) |
| `AndroidManifest.xml` audit (comments stripped) | `0` | **PASS** (no `dataSync`, no `READ_SMS`/`RECEIVE_SMS`/`READ_PHONE_STATE`, `specialUse` + `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`) |
| `SmsDiagnosticsScreen` real-send audit | `0` | **PASS** (cannot send SMS — zero `sendSms` calls, zero inputs) |

*(Verified: `flutter build apk --debug` was rebuilt after extracting `MultipartDispatchTracker.kt` and succeeded in `28.7s`. `npm audit fix --force` was NOT executed.)*

**NOT TESTED / `BLOCKED`:**
- Live Firebase project creation, Auth, Admin UID seed import, live Rules deploy, `google-services.json`, `flutterfire configure` — **`BLOCKED`** (Stage 4 user action).
- Real-device SMS send/receive, real Arabic multipart `sentIntent` callbacks on cellular radio, and physical reboot test — **`BLOCKED`** (user test number + approval required).

---

## 4. Remaining Risks & Open Issues
- **R-01 (`BLOCKED`):** Live Firebase project / Auth / Admin UID / Seed / Rules deploy pending user Console actions.
- **R-15 (Info):** 18 `info` deprecations from Flutter `3.47.2` (`package:flutter/material.dart` → `material_ui`/`cupertino_ui`).
- **R-16 (Low–Medium):** Flutter warns AGP `9.1.1` / Kotlin `2.4.10` will soon require `>= 9.3.1` / `>= 2.4.20`.
- **R-17 (Low):** `SmsProcessingService` foreground notification text is English-only.
- **R-18 (Medium):** Live Firebase queue listener not connected yet; physical Android 16 (`SM-S918U`) carrier SMS untested.
- **R-19 (Medium — Kotlin Coverage Gap):** Only `MultipartDispatchTracker` (5 JUnit tests) is currently unit-tested in Kotlin; `DispatchLedgerStore`, `SmsManagerHandler`, `PermissionHandler`, `SmsMethodChannel`, `SmsProcessingService`, `SmsDeliveryReceiver`, `BootCompletedReceiver`, and `MainActivity` lack automated Robolectric/instrumentation tests.
- **R-20 (Low — Dev Tooling):** `firebase-tools@14` warns Java `< 21` will drop support in `firebase-tools@15`.
- **R-21 (Low — Dev Dependencies):** `npm install` in `firebase/` reported 28 audit advisories (16 moderate, 11 high, 1 critical) in dev-only `node_modules` (not shipped in APKs).
- **R-07:** Release signing remains debug placeholder (`ADR-0004`, Stage 8).
