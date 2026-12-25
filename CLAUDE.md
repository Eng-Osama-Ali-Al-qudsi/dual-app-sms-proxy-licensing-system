# CLAUDE.md
# Dual-App SMS Proxy & Licensing System

## 1. Project Identity

Project: Dual-App SMS Proxy & Licensing System

Repository:
dual-app-sms-proxy-licensing-system

Technology:
- Flutter / Dart
- Android Native Kotlin
- Firebase Authentication
- Firebase Realtime Database
- Android SMS APIs

## 2. Project Objective

Build a secure dual-application SMS gateway and licensing
system consisting of:

1. sms_proxy_app: Android SMS gateway.
2. sms-client: Client application.
3. Firebase: Authentication and real-time backend.

## 3. Mandatory Development Rules

- Read this file and relevant rules before modifying code.
- Inspect the existing implementation before changing it.
- Never replace working functionality without evidence.
- Never invent project requirements.
- Never skip stages.
- Never implement future stages prematurely.
- Never claim a test passed without executing it.
- Never hide warnings, errors, or failed checks.
- Never delete user data or existing project files.
- Preserve the existing Android application identity.

## 4. Stage Governance

The project contains exactly eight development stages.

Stage 1: Project creation and environment verification.
Stage 2: Architecture and engineering foundations.
Stage 3: Claude Code rules, skills and development governance.
Stage 4: Firebase configuration and security.
Stage 5: SMS Proxy application.
Stage 6: Licensing and device approval.
Stage 7: SMS Client application.
Stage 8: Integration, testing and documentation.

Only work on the currently authorized stage.

A stage is complete only after:
- Implementation is complete.
- Required verification has been executed.
- Results are documented.
- User has reviewed and approved completion.

Do not automatically advance to the next stage.

## 5. Architecture

Use:
- Clean Architecture.
- Feature-First organization.
- Separation of concerns.
- Dependency inversion.
- Repository pattern where appropriate.
- Explicit dependency injection.

Each feature should separate:
- data
- domain
- presentation

Keep business logic independent from Flutter widgets and Firebase SDKs.

## 6. Security

- Never hardcode credentials or secrets.
- Never commit service account private keys.
- Never expose Firebase admin privileges in client applications.
- Validate authorization on every sensitive operation.
- Use restrictive Firebase Realtime Database rules.
- Never trust a client-provided device approval status.
- Never trust a client-provided license status.
- Do not log passwords, tokens, SMS contents or sensitive personal data.

## 7. SMS Processing

- Use Android Kotlin through MethodChannel.
- Channel name: com.sms_proxy/sms
- Use runTransaction for atomic queue claiming.
- Prevent duplicate message processing.
- Validate queue state transitions.
- Preserve processing and failure audit information.
- Do not use the Android dataSync foreground service type.
- Respect Android SMS permissions and background execution restrictions.

## 8. Testing

- Unit tests for business logic.
- Widget tests for UI behavior.
- Integration tests for Firebase workflows.
- Tests for concurrent queue claiming.
- Tests for unauthorized access.
- Tests for duplicate message prevention.

## 9. Communication

Before implementation:
1. Explain the intended change.
2. Identify affected files.
3. Identify risks.
4. Wait for authorization when the change crosses the current stage boundary.

After implementation:
1. List changed files.
2. List commands executed.
3. Report actual test results.
4. Report remaining issues.
5. Never claim unverified success.

## 10. Priority

User-approved project requirements take priority over
assumptions and generic coding preferences.

Do not silently change architecture, identifiers,
Firebase schema, permissions or stage boundaries.
