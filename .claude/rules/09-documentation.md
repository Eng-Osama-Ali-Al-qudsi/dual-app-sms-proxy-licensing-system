# 09 - Documentation Rules

- Keep documentation accurate, practical, and synchronized with actual implementation (never document unimplemented features as completed).
- Maintain the living project tracking files:
  - `docs/project/STAGE_TRACKER.md` — single source of truth for stage status and approval.
  - `docs/project/STAGE_<N>_REPORT.md` — immutable evidence report per completed stage.
  - `docs/project/CHANGELOG.md` and `docs/project/KNOWN_ISSUES.md` (Stage 8).
- Record significant architectural decisions as ADRs under `docs/architecture/adr/ADR-XXXX-<slug>.md` with Context, Decision, Evidence, and Consequences.
- Target documentation structure across stages:
  - `docs/architecture/` (`ARCHITECTURE.md`, `DATA_FLOW.md`, `DEPENDENCY_MAP.md`, `SECURITY_ARCHITECTURE.md`, `adr/`)
  - `docs/firebase/` (`FIREBASE_SETUP.md`, `DATABASE_SCHEMA.md`, `SECURITY_RULES.md`) — Stage 4
  - `docs/android/` (`SMS_PERMISSIONS.md`, `KOTLIN_INTEGRATION.md`, `BACKGROUND_EXECUTION.md`) — Stage 5
  - `docs/development/` (`DEVELOPMENT_SETUP.md`, `BUILD_GUIDE.md`, `TESTING_GUIDE.md`) — Stage 8
  - `docs/deployment/` (`RELEASE_GUIDE.md`) — Stage 8
- Maintain a clear `README.md` for both `sms_proxy_app` and `sms-client` (Stage 7/8).
- Clearly label planned/design-only diagrams as `Planned` and real verified items with command evidence.
- Never place credentials, private keys, personal phone numbers, or real customer data in docs.
