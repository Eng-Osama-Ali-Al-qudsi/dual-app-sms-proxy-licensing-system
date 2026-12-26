---
name: security-review
description: Threat-model and audit code, configs, Firebase rules, Android manifests, logs, and Git history for secrets, privilege escalation, privacy leaks, and unsafe SMS behavior.
---

# Security & Privacy Review

## When to Use
Use before closing Stages 3–8, whenever touching authentication, roles, licensing, device approval, Firebase rules, `AndroidManifest.xml`, logging, release signing, or `.gitignore`.

## Execution Steps
1. Read `docs/architecture/SECURITY_ARCHITECTURE.md`, `.claude/rules/03-firebase-security.md`, `.claude/rules/06-sms-safety.md`, and `.claude/rules/11-privacy.md`.
2. Scan modified and tracked files for secrets (API keys, passwords, private keys, service account JSON, keystore files, hardcoded UIDs, bearer tokens).
3. Verify `.gitignore` protects `.env*`, `serviceAccount*.json`, `firebase-adminsdk*.json`, `*.jks`, `*.keystore`, `key.properties`, and `local.properties`.
4. Audit authentication vs authorization: confirm no client-side role checks or hidden buttons act as sole security controls, no self-approval exists, and license expiration relies on server-authoritative time.
5. Audit logging and UI output: verify `SafeAppLogger`/`SensitiveDataRedactor` masks phone numbers/emails and redacts tokens, passwords, OTPs, and `message_body`.
6. Audit Android manifests & Kotlin code: minimal permissions only, no `dataSync` foreground service type, no incoming SMS interception, explicit rate limits and argument validation.
7. Classify findings by severity (`Critical`, `High`, `Medium`, `Low`, `Info`) with concrete file paths and remediation steps.

## Success Criteria
- Zero Critical or High unresolved security findings before release.
- Zero leaked secrets or unredacted sensitive logs.
- Every trust boundary documented with real server/platform enforcement (not client-only).

## Failure Criteria
- Hardcoded passwords, keys, tokens, or fabricated Firebase credentials in any file.
- Open Firebase rules or client-modifiable admin/approval/license/sent fields.
- Logging SMS contents or full phone numbers in diagnostics.
- Ignoring manifest over-privilege or `dataSync` foreground service type.

## Verification Tests
- Secret-pattern scan across repository files (excluding `.git/`, `build/`, `.dart_tool/`).
- Check `git status --short` for accidentally staged sensitive files.
- Execute Firebase negative authorization tests (Stage 4+) and unit tests for `SensitiveDataRedactor` / `Validators`.
- Review `AndroidManifest.xml` merged permissions before release (Stage 5/8).

## Handoff Report
Include threat scope reviewed, findings table (ID, Severity, Location, Risk, Remediation), secret-scan summary, privacy compliance verdict, and explicit sign-off status (`PASS`, `PASS WITH FINDINGS`, `FAIL`, or `BLOCKED`).
