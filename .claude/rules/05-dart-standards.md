# 05 - Dart Standards

- Target Dart `^3.13.2` with strict sound null safety; avoid unsafe `!` assertions unless immediately justified by an invariant.
- Comply with `analysis_options.yaml`: `strict-casts`, `strict-inference`, `strict-raw-types`, `avoid_dynamic_calls`, `avoid_print`, `cancel_subscriptions`, `close_sinks`, `directives_ordering`, `unawaited_futures`.
- Keep `domain/` files 100% pure Dart (no `dart:ui`, `package:flutter`, Firebase, or plugin imports).
- Prefer `final class`, `sealed class`, `abstract interface class`, and `const` constructors for immutable models, entities, and contracts.
- Explicitly declare return types on all public and private functions/methods.
- Handle `Future`s safely: `await` every async call or document intentional fire-and-forget; always cancel `StreamSubscription`s and close `StreamController`s / sinks.
- Avoid `dynamic` types; parse external maps defensively inside `data/mappers/`.
- Always use `Clock.nowUtc()` (never raw `DateTime.now()` in domain logic) so timestamps remain UTC and unit-testable.
- Prefer single quotes, trailing commas where formatted by `dart format`, and clear doc comments on public contracts.
- Do not introduce speculative abstractions, unused generics, or code-generation steps without a documented need.
