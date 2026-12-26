# ADR-0004: Secure Release Signing Strategy

- **Status:** Accepted (Documentation Only — No Keystore Generated Yet)
- **Date:** 2026-12-25
- **Stage:** Stage 2 — Architecture & Engineering Foundations

## Context
In `sms_proxy_app/android/app/build.gradle.kts`, the `release` build type currently uses `signingConfigs.getByName("debug")` (default Flutter template). Shipping a production APK/AAB signed with the debug keystore is insecure and unacceptable for distribution or Play/enterprise updates.

## Decision
1. **Do NOT generate keystores, passwords, or signing secrets** inside this repository or through automated commits.
2. For production release builds (Stage 8), load signing credentials exclusively from an **untracked** `sms_proxy_app/android/key.properties` file or CI/CD encrypted secret environment variables:
   - `storeFile` (absolute path outside repo, or securely injected in CI)
   - `storePassword`
   - `keyAlias`
   - `keyPassword`
3. Verify `.gitignore` already excludes `*.jks`, `*.keystore`, and `key.properties` (confirmed in root `.gitignore` and `sms_proxy_app/android/.gitignore`).
4. In Stage 8 (`build.gradle.kts` update), configure the `release` signingConfig to read `key.properties` when present, failing loudly on release builds if missing (rather than silently falling back to debug signing in CI/release pipelines).
5. Back up the production upload/release keystore in a secure offline vault; losing it prevents future in-place app updates.

## Manual Production Setup Reference (For Stage 8)
```powershell
# Run locally outside the repository by the project owner (never commit output):
keytool -genkey -v -keystore <secure-path>/sms-proxy-release.jks `
  -keyalg RSA -keysize 2048 -validity 10000 -alias sms_proxy_release
```
Then create `sms_proxy_app/android/key.properties` locally (ignored by Git):
```properties
storePassword=<from-secret-manager>
keyPassword=<from-secret-manager>
keyAlias=sms_proxy_release
storeFile=<absolute-path-to-jks>
```

## Consequences
- Zero risk of committing private signing keys or passwords.
- Clear, auditable production handoff path for Stage 8.
