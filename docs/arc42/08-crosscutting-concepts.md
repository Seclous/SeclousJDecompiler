# 8. Crosscutting Concepts

> Status: **Approved** (2026-12-02)

## 8.1 Centralized exception handling

1. **Services** throw low-level exceptions (`FileSystemException`, `FormatException`, `ProcessException`, `SqliteException`, own `ZipFormatException`, …).
2. **Data layer** catches at the repo boundary and calls `ExceptionMapper.map(Object error, StackTrace st)`, which returns a `sealed class AppException`:
   `ArchiveCorrupt`, `UnsupportedArchive`, `PathTraversalRejected`, `NestingTooDeep`, `ChecksumMismatch`, `ArchiveChanged`, `ClassFileCorrupt`, `EntryWriteFailed`, `JavaNotFound`, `JavaTooOld`, `DecompilerFailed`, `DecompilerTimeout`, `DecompilerUnavailable` (the decompiler process can't start), `DisassemblerUnavailable` (no `javap`: a JRE), `DisassemblerFailed` (`javap` failed or timed out), `WorkspaceLocked`, `WorkspaceSchemaMismatch`, `WorkspaceNotFound`, `WorkspaceCorrupt`, `WorkspaceDirectoryNotEmpty`, `WorkspaceOverlapsInput`, `InputNotFound`, `StorageFull`, `PermissionDenied`, `Unexpected`.
   The mapper is the **only** place that knows about low-level exception types.
3. **ViewModels** use `AsyncValue.guard`, so state carries an `AppException`.
4. **UI** renders errors through one widget/helper (`AppErrorView` / `showAppError`), which turns an `AppException` into a localized message (ARB key per subtype) plus optional details.
5. **Global safety net** in `main.dart`: `FlutterError.onError`, `PlatformDispatcher.instance.onError` and isolate error ports all log, map and show a non-fatal notice.
6. **Per-item errors** during scans/batches don't abort the job; they're stored as *findings* (item, AppException type, message) in the workspace DB.

## 8.2 Background jobs and concurrency

- CPU/IO-heavy work runs in isolates (`services/isolates`); the UI isolate only gets progress events.
- A job has: id, type, progress (done/total), cancellation token, a findings stream, and a final result.
- SQLite writes are batched (transactions of N rows) from one writer per workspace.

## 8.3 Internationalization

- `flutter gen-l10n`, `lib/l10n/app_en.arb` (template), `app_de.arb`.
- No hard-coded user-facing strings; a test checks key parity between EN and DE.
- Numbers, dates and file sizes are formatted with `intl` for the active locale.

## 8.4 Theming

- `AppTheme.light` / `AppTheme.dark` built from `AppColors` (reference palette), Material 3.
- `ThemeMode` (system/light/dark) persisted in settings.
- Code viewer syntax colors are part of the theme (light and dark variants).
- Golden tests render key screens in both modes.

## 8.5 Safety of file handling

- Zip-slip: entry names with `..` segments, absolute paths or drive letters are rejected (finding) and never written.
- Nesting depth limit (default 10).
- Input files are opened read-only, the workspace must not lie inside an input directory, and no input may lie inside the workspace (avoids self-scanning).
- No zip-bomb limits (decision; see Risks).

## 8.6 Logging

- Structured log to `<workspace>/logs/` and an app-level log; no network sink.
- Log entries never contain decompiled source content.

## 8.7 Testability

- Every service sits behind a Riverpod provider and can be overridden in tests.
- Checked-in fixtures in `test/fixtures/`: nested EAR/WAR/JAR, Spring Boot fat jar, multi-release jar, `.jmod`, zip-slip archive, case-collision/reserved-name archive, corrupt archive, obfuscated jar + `mapping.txt`.
- Java-dependent tests are tagged (`@Tags(['java'])`) and skipped when no Java ≥ 17 is available.
