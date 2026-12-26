# 10 - Error Handling Rules

- Use the typed `Result<T>` (`Success<T>` / `Err<T>`) and sealed `Failure` hierarchy (`ValidationFailure`, `UnauthorizedFailure`, `ForbiddenFailure`, `NotFoundFailure`, `ConflictFailure`, `NetworkFailure`, `PlatformFailure`, `UnexpectedFailure`) across domain and repository boundaries.
- Catch low-level SDK/platform exceptions (`FirebaseException`, `PlatformException`, `AppException`, I/O errors) strictly inside `data/` sources or repositories and map them cleanly to typed `Failure` values.
- Never throw raw SDK exceptions into widgets or swallow errors silently (`catch (_) {}` is forbidden).
- Give every `Failure` a stable machine-readable `code` suitable for localization and audit tracking, plus a safe user-facing `message` free of PII, secrets, or raw stack traces.
- Handle Kotlin `MethodChannel("com.sms_proxy/sms")` errors explicitly with typed error codes matching Dart `PlatformFailure` mappings.
- Render actionable UI feedback using `ErrorStateView` with retry where safe (never blindly retry non-idempotent SMS dispatches without checking queue/claim state).
- Preserve error and failure metadata (`failure_reason`, `processing_attempts`, `updated_at`) for queue diagnostics and audit trails without exposing message contents.
