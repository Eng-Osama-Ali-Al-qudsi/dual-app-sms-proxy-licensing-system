---
name: flutter-feature
description: Implement maintainable Flutter features using Clean Architecture, feature-first organization, Dart conventions and testable business logic.
---

# Flutter Feature Development

Before implementation:
- Inspect the existing feature.
- Identify domain, data and presentation responsibilities.
- Review dependencies and existing conventions.
- Identify affected tests.

Implementation:
- Keep domain independent from Flutter and Firebase.
- Define repository contracts in domain.
- Implement repository adapters in data.
- Keep presentation focused on UI and state.
- Handle loading, success and error states.
- Use dependency injection.
- Avoid duplicated business logic.
- Preserve backward compatibility.

Verification:
- Run dart format.
- Run flutter analyze.
- Run relevant unit tests.
- Run widget tests when UI changes.
- Report all failures honestly.

Do not introduce unrelated refactoring.
