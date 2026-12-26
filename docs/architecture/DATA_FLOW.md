# Data Flow

## 1. Stage 2 Internal Application Data Flow (`sms_proxy_app`)

```mermaid
flowchart LR
    UI["Presentation (ConsumerWidget / GoRouter)"] -->|"ref.watch / action"| P["Riverpod Providers & Notifiers"]
    P -->|"calls"| UC["Domain Use Case"]
    UC -->|"interface"| REPO_I["Domain Repository Interface"]
    REPO_I -.->|"implemented by"| REPO["Data Repository"]
    REPO -->|"Result<T>"| UC
    UC -->|"Result<T>"| P
    P -->|"Success / Failure / State"| UI
```

### Error Propagation Flow
1. Low-level exceptions (`AppException`, future Firebase/Platform exceptions) are caught inside `data/`.
2. Data repositories map exceptions into typed sealed `Failure` values (`ValidationFailure`, `UnauthorizedFailure`, `ForbiddenFailure`, `NotFoundFailure`, `ConflictFailure`, `NetworkFailure`, `PlatformFailure`, `UnexpectedFailure`).
3. Domain use cases and presentation controllers receive `Result<T>` (`Success<T>` or `Err<T>`).
4. Presentation renders reusable `LoadingStateView`, `EmptyStateView`, `ErrorStateView`, or data widgets using localized strings without leaking PII or raw stack traces.

### Configuration, Locale, Theme & Safe Logging Flow
- `ProviderScope` creates `appConfigProvider`, `clockProvider`, `appLoggerProvider`, `localeProvider`, `themeModeProvider`, and `goRouterProvider`.
- Changing locale (`ar` ↔ `en`) or theme (`system` / `light` / `dark`) in `SettingsScreen` updates `Notifier` state and rebuilds `MaterialApp.router` with updated `TextDirection` (`RTL` / `LTR`) and Material 3 `ThemeData`.
- All structured logs pass through `SafeAppLogger` → `SensitiveDataRedactor`, masking phone numbers, emails, bearer tokens, passwords, OTPs, and SMS bodies before emission.

---

## 2. Target End-to-End Dual-App Data Flow (Planned — Stages 4–7)

> **Status:** Design reference only. Not implemented yet in Stage 2.

```mermaid
sequenceDiagram
    participant Client as sms-client
    participant Auth as Firebase Auth
    participant RTDB as Firebase RTDB (Rules)
    participant Proxy as sms_proxy_app
    participant Kotlin as Kotlin SmsManager

    Client->>Auth: Sign in (Email/Password)
    Client->>RTDB: Request device activation (pending)
    Note over RTDB: Only verified Admin can approve
    Proxy->>RTDB: Admin approves device & issues license
    Client->>RTDB: Create SMS request (status: queued, UTC timestamps)
    Note over RTDB: Rules verify auth, ownership, device approval, active license
    Proxy->>RTDB: runTransaction() atomic claim (queued -> processing + claim_token)
    Proxy->>Kotlin: MethodChannel("com.sms_proxy/sms") sendSms
    Kotlin-->>Proxy: Delivery result / error code
    Proxy->>RTDB: Update status (sent | failed | retry_pending) + audit_logs
    RTDB-->>Client: Realtime status update
```

### Target SMS Queue State Machine (Stage 5)

```text
queued
  |
  v (atomic runTransaction with claim_token & claimed_at)
processing
  |
  +----> sent           (confirmed by native result callback)
  +----> failed         (terminal error or max attempts exceeded)
  +----> retry_pending  (transient failure, eligible for bounded retry)
```

### Consistency & Timestamp Rules
- All persisted event timestamps use **UTC**.
- Security-sensitive comparisons (license expiration, claim lease expiry) rely on **server-authoritative timestamps**, never device clock alone.
- Exactly-once SMS delivery is NOT guaranteed across abrupt process death after handoff to `SmsManager` and before Firebase status commit; idempotency keys (`request_id`) and reconciliation procedures mitigate ambiguity.
