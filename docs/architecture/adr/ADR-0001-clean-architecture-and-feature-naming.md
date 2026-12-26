# ADR-0001: Clean Architecture and Canonical Feature Naming

- **Status:** Accepted
- **Date:** 2026-12-25
- **Stage:** Stage 2 — Architecture & Engineering Foundations

## Context
The repository initialized `sms_proxy_app` with four pairs of empty duplicate feature directories (`auth`/`authentication`, `activation`/`device_activation`, `admin`/`administrator`, `sms_gateway`/`gateway_management`). Keeping duplicates introduces ambiguity and risks splitting code across inconsistent paths.

## Decision
1. Adopt **Feature-First + Clean Architecture** (`data`, `domain`, `presentation`) with SOLID principles and Repository Pattern.
2. Keep `domain/` strictly pure Dart (no Flutter UI, Riverpod, GoRouter, Firebase, or platform imports).
3. Standardize on **10 canonical feature names**:
   - `authentication` (removed empty `auth/`)
   - `device_activation` (removed empty `activation/`)
   - `device_approval`
   - `gateway_management` (removed empty `sms_gateway/`)
   - `sms_queue`
   - `sms_delivery`
   - `licensing`
   - `administrator` (removed empty `admin/`)
   - `audit_logs`
   - `dashboard`
4. Propagate errors across layers using sealed `Result<T>` and `Failure` types instead of throwing raw exceptions into UI.

## Consequences
- Single unambiguous home for every module.
- Business logic is unit-testable without Flutter widget trees or Firebase emulators.
- Slightly more boilerplate per feature, mitigated by keeping abstractions minimal and purposeful.
