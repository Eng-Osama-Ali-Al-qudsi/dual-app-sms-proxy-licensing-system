---
name: release-validation
description: Validate production release readiness for both Flutter apps covering signing, versioning, manifests, Firebase config, test gates, documentation, and blocked real-device sign-off.
---

# Release Validation

## When to Use
Use in Stage 8 (and prior to any production/pilot build of `sms_proxy_app` or `sms-client`).

## Execution Steps
1. Read `docs/project/STAGE_TRACKER.md`, `docs/architecture/adr/ADR-0003-android-toolchain-compatibility.md`, and `ADR-0004-release-signing-strategy.md`.
2. Confirm all prerequisite stages (1–7) are `APPROVED` by the user in `STAGE_TRACKER.md`.
3. Verify Android identity (`com.oqdigital.sms_proxy_app` for `sms_proxy_app`, and dedicated ID for `sms-client`), `versionName`/`versionCode`, and `AndroidManifest.xml` permissions (no debug-only flags, no `dataSync`).
4. Verify release signing configuration reads external untracked `key.properties` / CI secrets (never debug signing for production, never committed keystores/passwords).
5. Confirm production Firebase config (`google-services.json`, `firebase_options.dart`) points to the intended project and live RTDB rules have been deployed and verified (mark `BLOCKED` if not yet executed by user).
6. Run full quality gates across both apps (`flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test`, and release/debug build checks).
7. Verify documentation completeness: `README.md` for both apps, `docs/development/*`, `docs/deployment/RELEASE_GUIDE.md`, `CHANGELOG.md`, and `KNOWN_ISSUES.md`.
8. Verify physical-device SMS send/receive sign-off is explicitly recorded or left `BLOCKED`.

## Success Criteria
- All automated format, analyze, test, and build checks exit `0` for both independently buildable apps.
- Release artifact does NOT use debug signing and contains zero leaked secrets.
- Documentation accurately reflects implemented features, limitations (e.g., non-exactly-once SMS delivery), and known issues.
- Zero unapproved stage transitions or unverified live claims.

## Failure Criteria
- Shipping with `signingConfigs.getByName("debug")` or committed signing keys.
- Claiming production readiness while Firebase Rules or real-device SMS validation remain untested/`BLOCKED`.
- Broken independent builds, failing tests, or stale docs hiding known issues.

## Verification Tests
For each app (`sms_proxy_app`, `sms-client`):
```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```
Plus release artifact build check once owner provides untracked `key.properties` (otherwise mark signed release build `BLOCKED`).

## Handoff Report
Provide Go / No-Go / Conditional Go verdict, per-app gate table (`PASS`/`FAIL`/`BLOCKED`/`NOT TESTED`), signing & manifest audit, live Firebase & real-device status, remaining known issues, and rollback/support checklist.
