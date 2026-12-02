---
name: new-feature
description: Scaffold a new feature module in the SeclousJDecompiler Flutter app (domain/data/state/presentation/services + tests + EN/DE l10n keys) following the project's layered MVVM architecture. Use whenever adding a new capability, screen, repository or use case to app/lib.
---

# New feature scaffold

The architecture mirrors the reference repo `github.com/Avdiji/flutter_supabase_login`
(`supabase_login_setup/lib`). Read `docs/arc42/05-building-block-view.md` and
`docs/arc42/08-crosscutting-concepts.md` before you start if they aren't in context.

## Inputs

- `<feature>`: snake_case feature name (e.g. `java_runtime`).
- What it does, which services (filesystem, zip, process, db, …) it needs, and whether it has a screen.

## Steps

1. **Domain** (`app/lib/core/<feature>/domain/`): pure Dart, **no** `package:flutter` imports.
   - `<feature>_entity.dart` (or a more specific name): `final class`, immutable, `const` constructor, `final` fields.
   - `<feature>_repo.dart`: `abstract interface class <Feature>Repo { … }`, async methods returning entities.
   - `<feature>_usecases.dart`: one `final class <Verb><Noun>UseCase` per operation, holding the repo and exposing `call(...)`.
2. **Services** (`app/lib/services/<area>/`), only if new I/O is needed:
   - A `final class <Thing>Service` wrapping the raw API; service models are suffixed `In` (`<thing>_in.dart`).
   - A `Provider<<Thing>Service>`. If it needs async init, the provider throws `UnimplementedError('Must be overridden in main.dart')` and `main.dart` overrides it (see `keyValueStoreProvider`).
   - Services throw low-level exceptions (or specific `AppException`s when only they can know the meaning, e.g. `JavaTooOld`).
3. **Data** (`app/lib/core/<feature>/data/<feature>_repo_impl.dart`):
   - `final class <Feature>RepoImpl implements <Feature>Repo`; maps `…In` models to entities.
   - Wrap every public method body in `guardExceptions(() async { … })` so all errors leave the data layer as `AppException`.
   - Put the `Provider<<Feature>Repo>` in the same file.
4. **State / ViewModel** (`app/lib/core/<feature>/state/<feature>_provider.dart`):
   - `final class <Feature>Notifier extends AsyncNotifier<T>` (or `Notifier<T>`); actions set `AsyncLoading` and then `AsyncValue.guard(...)`.
   - Create use cases with `ref.read(<feature>RepoProvider)` inside the action.
   - `final <feature>Provider = AsyncNotifierProvider<…>(<Feature>Notifier.new);`
5. **Errors**: if the feature introduces a new failure mode, add a `final class` subtype to the sealed
   `AppException` (`app/lib/core/common/errors/app_exception.dart`), map it in `ExceptionMapper` if it
   comes from a low-level exception, and add its message to the exhaustive switch in
   `app/lib/presentation/common/errors/app_exception_message.dart`. The compiler enforces the switch.
6. **Presentation** (`app/lib/presentation/<screen>/<screen>_screen.dart`):
   - `ConsumerWidget`/`ConsumerStatefulWidget` that only watches/reads providers from `core/*/state`.
   - Never import `core/*/data` or `services/` from presentation (the architecture test fails).
   - Colors/text styles only from `Theme.of(context)` (code text: `CodeTheme` extension), spacing from `Spacing`; strings only from `context.l10n`.
   - Errors via `AppErrorView` / `showAppError`.
   - Register the route in `app/lib/config/routes.dart`.
7. **l10n**: add keys to `app/lib/l10n/app_en.arb` (with `@key` description) **and** `app_de.arb`,
   then run `fvm flutter gen-l10n` (from `app/`).
8. **Tests** (mirror the `lib/` path under `app/test/`):
   - Use cases + repo impl with fake services (implement the service class or override its provider).
   - Notifier via `ProviderContainer(overrides: […])`.
   - Widget test for each screen in light **and** dark theme, in EN and DE.
   - New `AppException` subtype: add it to the list in `test/presentation/common/errors/app_exception_message_test.dart`.
9. **Verify** (from `app/`): `fvm dart fix --apply`, `fvm dart format .`, `fvm flutter analyze` (no issues), `fvm flutter test --coverage`, `fvm dart run tool/check_coverage.dart`.
10. **Self-documentation**: update `CLAUDE.md` (decision log / conventions) if something new was
    decided. If `docs/` (feature list, arc42) should change, use the `propose-doc-change` skill and
    don't edit `docs/` directly.

## Style reminders

- `final class` by default; `final` locals; `const` wherever possible. **No `final` on parameters** (Dart 3.14 `extraneous_modifier`).
- One public type per file (except a class + its provider).
- Absolute `package:seclous_jdecompiler/...` imports. Material comes from `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Tests that pump widgets use `tester.pumpScreen(...)` + `defaultTestOverrides()` from `test/helpers/pump_app.dart`.
- Services are `final class`, so tests use real services over in-memory backends (e.g. `fakeSharedPreferences`) or override the repo provider with a fake implementing the repo interface.
