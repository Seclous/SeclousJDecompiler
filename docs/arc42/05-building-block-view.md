# 5. Building Block View

> Status: **Approved** (2026-12-02)
> Main-window layout: Dashboard first (see `docs/ui-guidelines.md` §9).

## 5.1 Level 1: layers

Mirrors `Avdiji/flutter_supabase_login`, MVVM(ish):

```
lib/
├── main.dart                 bootstrap: global error handlers, async init, ProviderScope overrides
├── app.dart                  MaterialApp: theme, darkTheme, themeMode, localizations, routes
├── config/                   theme.dart, constants.dart (AppColors, Styling), routes.dart, adaptives.dart
├── l10n/                     app_en.arb (template), app_de.arb
├── core/
│   ├── common/               shared: errors/ (AppException, ExceptionMapper), result & job types, logging
│   └── <feature>/
│       ├── domain/           entities, abstract interface repos, use cases       (pure Dart, no Flutter)
│       ├── data/             repo implementations + their Provider<Repo>
│       └── state/            ViewModels: Notifier/AsyncNotifier + providers
├── presentation/
│   ├── common/widgets/       reusable widgets (theme-driven, l10n only)
│   └── <screen>/             screens; ConsumerWidgets that watch ViewModels only
└── services/                 low-level adapters: filesystem, zip, class-file parser, sqlite, java process, isolates
```

**Dependency rule:** `presentation → state → domain ← data → services`.
`domain` depends on nothing; `presentation` never touches `data` or `services` directly.

| Layer | Responsibility | Reference repo example |
|-------|----------------|------------------------|
| View (`presentation/`) | Rendering, user input, navigation; no logic beyond formatting | `login_screen.dart` |
| ViewModel (`core/*/state/`) | UI state as `AsyncValue`, calls use cases, `AsyncValue.guard` | `AuthNotifier` |
| Domain (`core/*/domain/`) | Entities, repo interfaces, use cases (`call()`) | `LoginUseCase`, `AuthRepo` |
| Data (`core/*/data/`) | Implements repos, maps service models (`…In`) to entities, maps exceptions | `AuthRepoImpl` |
| Services (`services/`) | Raw I/O, no domain knowledge | `SupabaseAuthClientService` |

## 5.2 Level 2: feature modules (`core/<feature>`)

| Feature | Responsibility | Main services used |
|---------|----------------|--------------------|
| `workspace` | Create/open/close a workspace, schema migrations, workspace-level settings | sqlite, filesystem |
| `scan` | Walk inputs, detect archives by magic bytes, recurse into nesting, SHA-256 dedup, nesting-depth limit, zip-slip rejection | filesystem, zip, isolates |
| `extraction` | Write entries byte-identically, CRC32 check, reversible name escaping + mapping | zip, filesystem, sqlite |
| `inspection` | Manifest, `pom.properties`, multi-release info, hashes; class header/version/flags | class-file parser |
| `xref` | Constant-pool index (explicit, incremental job per SHA-256): class → referenced classes/members (incl. descriptor and annotation types); used-by; archive dependency graph and unresolved classes (derived by SQL after each run; JDK classes resolved by a built-in platform-package list). Unparsable classes become `ClassFileCorrupt` findings; connection search (F12): a two-sided, level-by-level search over `xref_refs` (outgoing from A, incoming to D, batched SQL per level), then every simple path up to N hops is listed from the classes found on both sides. The index records each reference with its kind (inheritance, annotation, type use, field, method, generic signature, reflection string); configuration links (`META-INF/services`, `ejb-jar.xml`, Spring XML) are read by the *Index* job into their own table with file and line; dispatch hops are derived at search time by reversing inheritance references; the search uses only the kinds the filter allows, while *Usages*, archive dependencies and unresolved references use only the explicit kinds (DB schema v10; the migration drops the xref index, re-index once) | class-file parser, zip, sqlite, isolates |
| `decompilation` | Lazy + batch decompile, context libraries, cache, fallback, timeouts | java process (bridge), filesystem |
| `bytecode` | `javap -c -p` per class file if the configured Java is a JDK: class bytes written to `tmp/javap` for the call, 30 s timeout, recent results cached in memory | java process, inspection |
| `code_view` | Java and `javap` tokenizers for highlighting; type-link resolution (imports, package, nested classes) against the classes the xref index says a class references | xref (data only) |
| `java_runtime` | Detect/validate Java (version ≥ 17, `javap` presence), persist the user-chosen path | process, filesystem |
| `search` | Name search (scan inventory + xref index) + text search: an FTS5 trigram index over text entries, constant-pool strings and decompiled sources, filled incrementally by the *Index* job and by decompilation; the single-file scope reads the file directly | sqlite, inspection |
| `mapping` | Parse ProGuard/R8 `mapping.txt`, provide original↔obfuscated lookups | filesystem |
| `export` | Inventory to JSON/CSV | filesystem |
| `settings` | Theme mode, locale, Java path (app-level, outside workspaces) | shared_preferences / file |
| `jobs` | Long-running background jobs (progress stream, cancellation, findings) used by scan/extraction/decompile/index. `services/jobs` provides the generic isolate runner (cooperative cancel, kill after 2 s, messages, error propagation); each feature keeps its own job ViewModel | isolates |

## 5.3 Level 2: workspace on disk

```
<workspace>/
├── workspace.db                 SQLite: inputs, archives, entries, name mapping, classes, refs (`xref_*`, `indexed_archives`), findings, FTS
├── workspace.lock               exclusive OS lock while the workspace is open (one app instance per workspace)
├── tmp/                         temporary files (`tmp/scan`, `tmp/inspect`, `tmp/index`: nested archives > 64 MB read during a scan, inspection or index run; `tmp/javap`: the class file `javap` reads), removed afterwards
├── extracted/<sha256>/…         one folder per unique archive, named by its SHA-256 (archive ids change on rescans), mirroring entry paths (escaped)
├── (decompiled sources)         stored in workspace.db (`decompiled_classes`, `decompiled_archives`), not as files: avoids up to 1M small files (AV/disk, R2); a `decompiled/` folder is only for a later export
├── exports/
└── logs/
```

The tree shown to the user is built from the DB (`app.ear!/web.war!/WEB-INF/lib/core.jar!/…`).
Duplicate archives (same SHA-256) are extracted once and appear at every location.
`workspace.db` is identified by `PRAGMA application_id` (0x534A4443, "SJDC") and carries its schema version in
`PRAGMA user_version`; foreign or newer databases are rejected before anything is written.
