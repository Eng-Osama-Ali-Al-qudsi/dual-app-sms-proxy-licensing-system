# System Architecture

## Architecture Style

The system uses a modular Monorepo with two independently
buildable Flutter Android applications.

The internal application architecture uses:

- Clean Architecture
- Feature-First organization
- Domain-driven modeling where useful
- Repository pattern
- Dependency inversion

## Applications

### 1. SMS Proxy

Responsibilities:
- Administrator authentication
- Gateway registration
- Device activation
- Device approval
- SMS permissions
- Native SMS delivery
- Background processing
- Atomic queue claiming
- Delivery status reporting

### 2. SMS Client

Responsibilities:
- User authentication
- Gateway discovery by phone number
- Device activation request
- License verification
- SMS request creation
- Message lifecycle tracking

## Firebase

Services:
- Firebase Authentication
- Firebase Realtime Database

Security:
- Locked Mode initially
- Deny by default
- Ownership validation
- Administrator authorization
- Device approval protection
- Atomic queue operations

## SMS Lifecycle

queued -> processing -> sent

Failure handling and retry behavior must be explicitly
defined before implementation.

## Native Android Integration

Flutter communicates with Kotlin using:

MethodChannel:
com.sms_proxy/sms

Native SMS implementation remains isolated from
domain and presentation layers.

## Important Constraints

- No dataSync foreground service type.
- No exposed administrator credentials.
- No client-side self-approval.
- No non-atomic queue claiming.
- No real SMS testing without authorized device verification.

## Architecture Decisions

Detailed decisions must be recorded in separate ADR files.
