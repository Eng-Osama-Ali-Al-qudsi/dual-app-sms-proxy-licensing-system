# Stage Tracker — Dual-App SMS Proxy & Licensing System

> **Strict Stage Governance:** لا يتم تسجيل أي مرحلة بحالة `APPROVED` إلا بعد مراجعة المستخدم وموافقته الصريحة. لا يُسمح ببدء مرحلة جديدة قبل اعتماد المرحلة الحالية.

## Allowed Status Values

- `NOT_STARTED`
- `IN_PROGRESS`
- `BLOCKED`
- `READY_FOR_REVIEW`
- `APPROVED`
- `FAILED`

---

## Summary Table

| Stage | Name | Status | Approval Decision | Last Updated (UTC) |
|---|---|---|---|---|
| 1 | Project Creation & Environment Verification | `APPROVED` | APPROVED_BY_USER | 2026-12-25 |
| 2 | Architecture & Engineering Foundations | `APPROVED` | APPROVED_BY_USER | 2026-12-25 |
| 3 | Claude Code Rules, Skills & Governance | `APPROVED` | APPROVED_BY_USER | 2026-12-26 |
| 4 | Firebase Configuration & Security | `BLOCKED` | BLOCKED_USER_ACTION | 2026-12-26 |
| 5 | SMS Proxy Application | `BLOCKED` | LOCAL_APPROVED | 2026-12-26 |
| 6 | Licensing & Device Approval | `NOT_STARTED` | NOT_REQUESTED | 2026-12-25 |
| 7 | SMS Client Application | `NOT_STARTED` | NOT_REQUESTED | 2026-12-25 |
| 8 | Integration, Testing & Documentation | `NOT_STARTED` | NOT_REQUESTED | 2026-12-25 |

---

## Stage Details

### Stage 1 — Project Creation & Environment Verification

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-25)
- **Report:** [STAGE_1_REPORT.md](STAGE_1_REPORT.md)
- **Summary:** Full environment, repository, identity, missing-files, duplicate-folder, and risk verification completed. `dart format`, `flutter analyze`, and `flutter test` passed. Approved by user to proceed to Stage 2.

---

### Stage 2 — Architecture & Engineering Foundations

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-25)
- **Report:** [STAGE_2_REPORT.md](STAGE_2_REPORT.md)
- **Summary:** Consolidated 4 empty duplicate feature folders into 10 canonical modules, added Riverpod `3.5.0`, GoRouter `18.2.1`, `flutter_localizations`, `intl 0.20.3`, built Clean Architecture core/app/shared/dashboard foundations with live Arabic RTL / English LTR and Light/Dark themes, added 18 passing tests, verified Android debug APK build with Gradle `9.3.1`/AGP `9.1.0`/Kotlin `2.4.0`/Java `17`, wrote `DATA_FLOW.md`, `DEPENDENCY_MAP.md`, `SECURITY_ARCHITECTURE.md`, and `ADR-0001`..`ADR-0004`.

---

### Stage 3 — Claude Code Rules, Skills & Governance

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-26)
- **Report:** [STAGE_3_REPORT.md](STAGE_3_REPORT.md)
- **Summary:** Upgraded `CLAUDE.md`, completed 12 governance rules (`00`..`11`), standardized 4 existing skills and created 4 new skills (`android-sms`, `architecture-review`, `security-review`, `release-validation`) with valid YAML frontmatter and 6/6 required sections. Automated checks passed with 0 errors.

---

### Stage 4 — Firebase Configuration & Security

- **Status:** `BLOCKED` (local artifacts complete; live Firebase Console/CLI/Emulator steps require user action)
- **Report:** [STAGE_4_REPORT.md](STAGE_4_REPORT.md)
- **Completed Locally:**
  - [x] Confirm `firebase` CLI, `flutterfire` CLI, `google-services.json`, and `firebase_options.dart` are not yet present
  - [x] Author strict deny-by-default `firebase/firebase_rtdb_rules.json` (9 collections, `$other: false`, monotonic license revision, server-time `now`, atomic queue claim transitions, stale lease recovery, append-only PII-free `audit_logs`)
  - [x] Author `firebase/firebase_rtdb_seed.json` (placeholder `REPLACE_WITH_REAL_ADMIN_UID`, zero fake UIDs/passwords)
  - [x] Author `firebase/firebase.json`, `firebase/.firebaserc.example`, `firebase/package.json`, `firebase/database.rules.test.mjs`
  - [x] Update root `.gitignore` to exclude `.firebaserc`, `firebase/node_modules/`, `google-services.json`, `firebase_options.dart`
  - [x] Write `docs/firebase/DATABASE_SCHEMA.md`, `SECURITY_RULES.md`, and `FIREBASE_SETUP.md`
  - [x] Run local JSON parse, security invariants, JS syntax (`node --check`), and secret pattern checks (`TOTAL_ERRORS: 0`)
- **Blocked (User Action Required):**
  - [ ] Install `firebase-tools` and `flutterfire_cli` (`firebase login`)
  - [ ] Create real Firebase project & register Android app `com.oqdigital.sms_proxy_app`
  - [ ] Enable Email/Password Authentication & create real Admin account (obtain real UID)
  - [ ] Create Realtime Database in Locked Mode
  - [ ] Run `cd firebase && npm install && npm run test:rules` (verify rules in emulator)
  - [ ] Import live seed (with real Admin UID) and deploy `firebase_rtdb_rules.json`
  - [ ] Place `google-services.json` locally and confirm readiness
- **Approval Decision:** `BLOCKED_USER_ACTION`

---

### Stage 5 — SMS Proxy Application

- **Status:** `BLOCKED` *(incomplete until Stage 4 live Firebase integration & real-device SMS test pass)*
- **Approval Decision:** `LOCAL_APPROVED` *(local components approved by user on 2026-12-26)*
- **Report:** [STAGE_5_LOCAL_REPORT.md](STAGE_5_LOCAL_REPORT.md)
- **Completed Locally:**
  - [x] Set `compileSdk = 37` in `sms_proxy_app/android/app/build.gradle.kts` (preserving `com.oqdigital.sms_proxy_app`)
  - [x] Update `ADR-0003` and author `ADR-0005` (`specialUse` FGS + `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`, no `dataSync`, no WorkManager yet)
  - [x] Update `firebase/firebase_rtdb_rules.json`, `database.rules.test.mjs`, `DATABASE_SCHEMA.md`, and `SECURITY_RULES.md` to enforce `dispatch_started_at`, `sent_intent_result`, `sent_result_code`, and `dispatch_ambiguous_no_auto_retry` anti-duplication guarantees
  - [x] Implement minimal least-privilege `AndroidManifest.xml` (no `READ_SMS`, no `RECEIVE_SMS`, no `READ_PHONE_STATE`, no `dataSync`)
  - [x] Implement Kotlin layer: `MainActivity.kt`, `SmsDeliveryResult.kt`, `DispatchLedgerStore.kt` (sync `commit()`), `MultipartDispatchTracker.kt`, `PermissionHandler.kt`, `SmsManagerHandler.kt` (`divideMessage`/`sendMultipartTextMessage`/`sentIntent` + SIM/perm checks), `SmsMethodChannel.kt` (`com.sms_proxy/sms`), `SmsProcessingService.kt` (`specialUse`), `SmsDeliveryReceiver.kt`, `BootCompletedReceiver.kt`
  - [x] Implement Dart pure-domain & platform layers: `sms_platform_contract.dart`, `method_channel_sms_client.dart`, `sms_queue` (`SmsQueueItem`, `SmsQueueTransitionPolicy`, `DispatchQueueItemUseCase`, repositories), `sms_delivery` (`SmsRateLimiter`, repositories, Riverpod controller, bilingual AR RTL / EN LTR `SmsDiagnosticsScreen`)
  - [x] Write `docs/android/SMS_PERMISSIONS.md`, `KOTLIN_INTEGRATION.md`, `BACKGROUND_EXECUTION.md`
  - [x] Run `dart format`, `flutter analyze` (0 errors/0 warnings/18 Flutter 3.47 info), `flutter test` (`31/31 PASS`), real Kotlin JUnit (`5/5 PASS`), real Firebase RTDB Emulator rules (`9/9 PASS` on `demo-sms-proxy`), Manifest/Kotlin/domain checks, and rebuilt `flutter build apk --debug` after `MultipartDispatchTracker.kt` (`EXIT=0`, `28.7s`)
- **Blocked (User Action / Stage 4 Required):**
  - [ ] Live Firebase Auth & RTDB `runTransaction` adapter (awaits Stage 4 live project & `flutterfire configure`)
  - [ ] Real-device SMS send/receive, Arabic multipart carrier test & reboot verification (awaits user-provided test destination number & approval)

---

### Stage 6 — Licensing & Device Approval

- **Status:** `NOT_STARTED`
- **Remaining:** Awaits Stage 5 approval.
- **Approval Decision:** `NOT_REQUESTED`

---

### Stage 7 — SMS Client Application

- **Status:** `NOT_STARTED`
- **Remaining:** Awaits Stage 6 approval.
- **Approval Decision:** `NOT_REQUESTED`

---

### Stage 8 — Integration, Testing & Documentation

- **Status:** `NOT_STARTED`
- **Remaining:** Awaits Stage 7 approval. Real SMS & production keystore setup remain gated for Stage 8.
- **Approval Decision:** `NOT_REQUESTED`
