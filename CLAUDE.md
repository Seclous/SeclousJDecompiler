# CLAUDE.md — SeclousJDecompiler

Flutter desktop app (Windows + Linux x64) to recursively find, extract, inspect and decompile
Java archives (jar/war/ear/zip/jmod/…), losing as little original information as possible.

> **Status:** Scaffolded (theming, l10n EN/DE, settings feature, centralized exception handling, tests) + main-window **dashboard frame**
> + **workspace feature (F10)**: create/open/close/switch, inputs, recent list, lock, SQLite DB (drift)
> + **scan feature (F1)**: isolate scanner, own ZIP reader, inventory in DB schema v2, overview with job/stats/chart/lists. Tabs other than the overview are placeholders.
> + **extraction feature (F2)**: incremental isolate job → `<ws>/extracted/<sha256>/`, portable escaped names, CRC32 verify, DB schema v3, overview *Extract* button + job/status cards.
> + **inspect feature (F3)**: own class-file parser, archives read in place (input / parent's extracted copy / nested chain), DB schema v4 (GAV + flags),
> **Archives tab** (list d1, archive detail d2, class view d3 with outline · source · hex, entry hex/text view).
> + **decompile feature (F4)**: Java detection + settings, long-lived JVM bridge (Vineflower → CFR), lazy cached source view, batch job, DB schema v5.
> + **xref feature (F6)**: incremental isolate index job (constant pools → DB schema v6), class view *Usages*, archive *Dependencies* sub-tab, unresolved references (no top-level Dependencies tab).
> No code viewer (highlighting)/bytecode/search yet; Classes/Findings tabs are placeholders. Top-level tabs: Overview · Archives · Classes · Findings.
> Before architectural work, read `docs/arc42/README.md` (especially §5 building blocks, §8 crosscutting concepts).

## Self-maintenance rules (read first)

1. **This file is self-updated by Claude.** Whenever a decision is made, a convention is
   established, a command/script is added, or something here becomes wrong, update this file
   in the same change. No approval needed. Keep it short: facts and rules, not prose.
2. **Everything else under `docs/` (arc42, feature list, quality requirements, UI guidelines,
   ADRs) changes only after explicit user approval.** Propose the change (diff or summary)
   first, apply after "approved". **Exception:** `docs/TODO.md` is maintained by Claude without
   approval — update it in the same change whenever a feature/sub-feature is started, finished or re-scoped.
3. Record every resolved decision in the *Decision log* below (date, decision, short why).
   When a decision becomes an ADR in `docs/`, link it here.
4. Never put secrets, credentials or customer data into the repo or into this file.

## Decision log

| Date       | Decision | Why |
|------------|----------|-----|
| 2026-12-02 | Repo `SeclousJDecompiler`; Flutter desktop; targets Windows x64 + Linux x64 | User requirement |
| 2026-12-02 | `CLAUDE.md` self-updated; other docs only after user approval | User requirement |
| 2026-12-02 | Desktop app only (no server, no CLI); Flutter pinned via **fvm** | User decision |
| 2026-12-02 | Java: detect system Java; if missing or < 17, prompt user for a Java home path (persisted in settings). No bundled/downloaded JRE | User decision; minimal setup without large installer |
| 2026-12-02 | **No network access, ever.** Vineflower + CFR jars are bundled in the app | Offline tool; confidentiality of analysed jars |
| 2026-12-02 | Sources-jar lookup dropped (needed network) | User decision |
| 2026-12-02 | Bytecode tab uses `javap -c -p` from the configured Java if present (JDK), otherwise hidden | User decision |
| 2026-12-02 | MVP = scan + extract + inspect, decompile + code viewer, cross-reference index | User decision |
| 2026-12-02 | Persistence: user-chosen workspace dir (files mirror nesting) + SQLite DB inside it (inventory, hashes, xref) | Reopen without rescan |
| 2026-12-02 | Architecture mirrors github.com/Avdiji/flutter_supabase_login (see *Architecture conventions*) | User decision |
| 2026-12-02 | Riverpod **3.x without codegen** | Current major, same patterns as reference |
| 2026-12-02 | i18n via gen-l10n/ARB: English (template) + German | User decision |
| 2026-12-02 | Legal caveat in docs only, no in-app dialog | User decision |
| 2026-12-02 | Release artifacts: Windows portable `.zip`, Linux `.tar.gz` | User decision |
| 2026-12-02 | On-disk names: reversible escaping for case collisions / reserved / illegal names on **all** OSes, original↔disk mapping in SQLite, UI shows originals; `\\?\` long paths on Windows | Lossless + portable workspaces |
| 2026-12-02 | Scale target: ~5k archives / ~1M classes (streaming, isolates, virtualized UI, batched DB writes) | User decision |
| 2026-12-02 | Tests: unit + widget + golden (light/dark) + integration_test on Win/Linux; coverage ≥ 80% on `lib/core` + `lib/services`; fixture jars checked in | User decision |
| 2026-12-02 | Agentic workflow: project skills in `.claude/skills/` (scaffold feature, propose doc change, …) | User decision |
| 2026-12-02 | Decompilation lazy on open (cached) + explicit batch job with progress/cancel | User decision |
| 2026-12-02 | MVP extras: search (names via index + full-text over decompiled sources), inventory export (JSON/CSV), ProGuard/R8 `mapping.txt` support. Archive diff → backlog | User decision |
| 2026-12-02 | Theme: reference palette (amber/slate/navy), Material 3, `ThemeMode.system` + persisted Light/Dark/System toggle | User decision |
| 2026-12-02 | License: proprietary / internal. Ship Vineflower (Apache-2.0) + CFR (MIT) notices | User decision |
| 2026-12-02 | Language of docs, comments, commits: English | User decision |
| 2026-12-02 | Min OS: Windows 11 x64, Ubuntu 24.04+ x64 | User decision |
| 2026-12-02 | **No zip-bomb protection** (assume benign archives). Zip-slip rejection, nesting depth limit and SHA-256 dedup stay | User decision; zip-slip is a path-safety bug, not a resource limit |
| 2026-12-02 | Flutter: latest **stable** release at scaffolding time, pinned in `.fvmrc` (Flutter has no LTS channel) | User asked for "latest LTS" |
| 2026-12-02 | Own streaming ZIP central-directory reader (`RandomAccessFile` + raw `ZLibDecoder`), not `package:archive` | Memory at 1M classes, jmod offset, ZIP64 |
| 2026-12-02 | Long-lived Java **bridge jar** (Java sources in repo) hosting Vineflower + CFR + ASM, JSON-lines over stdio; mappings applied via ASM `ClassRemapper` in memory | No JVM startup per lazy decompile; correct mapping application |
| 2026-12-02 | DB: `drift` over `sqlite3`, FTS5 for full-text search | Typed queries, migrations |
| 2026-12-02 | Quality targets: scan 5k/1M ≤ 15 min, lazy decompile ≤ 2 s p95, name search ≤ 200 ms, decompiler timeout 30 s → CFR | Approved in arc42 §10 |
| 2026-12-02 | arc42 §1–5, 8, 10–12 approved → `docs/arc42/` | User approval |
| 2026-12-02 | Scaffold: Flutter app in `app/` (package `seclous_jdecompiler`, org `com.seclous`), Flutter **3.50.1** / Dart 3.14; platforms windows + linux only | Keeps docs/tooling (and later the Java bridge) beside the app, like the reference repo's subfolder |
| 2026-12-02 | Material via `material_ui` package (Flutter 3.50 template default) + its localization delegates | Material decoupled from framework |
| 2026-12-02 | App-level settings (theme, language) in `shared_preferences`; workspace data will live in the workspace SQLite DB | Settings aren't workspace-bound |
| 2026-12-02 | Dark-mode secondary text `#94A3B8` instead of reference `#2C3D57` | Reference value unreadable on `#0E1420` (WCAG) |
| 2026-12-02 | Architecture + offline rules enforced by tests (`test/architecture/`), ARB parity by `test/l10n/` | Self-enforcing conventions |
| 2026-12-02 | No `final` on parameters | Dart 3.14 `extraneous_modifier`; `dart fix` removes them |
| 2026-12-02 | docs: README, feature list, UI guidelines approved; arc42 CV3 updated (no `final` params) | User approval |
| 2026-12-02 | Main-window layout: **Dashboard first** (`mockups/3-dashboard.html`): top bar with workspace switcher + top-level tabs (Overview, Archives, Classes, Dependencies, Findings) + global search; Overview = stats cards, Java-version chart, largest archives, latest findings, jobs; drill-down from there | User chose among 6 mockups |
| 2026-12-02 | docs: UI guidelines §9 Main window (Dashboard first); B2 closed; arc42 §1.2/§5/R13 updated | User approval |
| 2026-12-02 | Drill-down views accepted as mocked (`mockups/d1–d6`): Archives tab, archive detail, class view (in-page, not a separate window), Classes tab, Dependencies tab (graph/matrix/table), Findings tab; incl. strings/constants search and unresolved-references list | User approval of mockups |
| 2026-12-02 | docs: UI guidelines §9 drill-down views; feature list F6.4 (unresolved refs) + F7.3 (string-constant search); R13 narrowed to CI/release | User approval |
| 2026-12-02 | Dashboard frame = `presentation/dashboard/` (`DashboardScreen` at route `/`, replaces the placeholder home): top bar (~~logo~~ removed later, workspace switcher, `DashboardTab` tabs, search, settings), `IndexedStack` of tab pages, status bar (workspace path). Selected tab is local widget state (no provider) until something outside the screen needs it | Pure UI state; IndexedStack keeps per-tab state |
| 2026-12-02 | Shortcuts `Ctrl+F` (focus search) and `Ctrl+,` (settings) via `CallbackShortcuts` on the dashboard; listed in hint/tooltip | UI guidelines §7 |
| 2026-12-02 | Without a workspace: switcher + search disabled (search has an explanatory tooltip), every tab shows `EmptyStateView` | UI guidelines §6 |
| 2026-12-02 | Theme: `outlineVariant` = border (`#DDD8CF` / `#2C3A52`), `surfaceContainerHighest` = alt surface (`#EDEAE4` / `#172031`), `DividerTheme` uses the border; frame sizes in `Styling` (top bar 44, status bar 26) | Colors from `mockups/mockup.css` |
| 2026-12-02 | ~~Top bar never overflows: tab strip scrolls horizontally, search shrinks (max 280 px)~~ → superseded below | Narrow windows / wide fonts |
| 2026-12-02 | Top bar: **no logo / app title** (title only in the window title). Left: workspace switcher + tabs; right: search (max 280 px, right-aligned) + settings. When the tab strip (labels measured with `TextPainter`, w600, M3 button padding/min width) + `Styling.searchFieldMinWidth` (160) don't fit, the tabs collapse into a three-dots `MenuAnchor` (`dashboard.tabsMenu`, items `dashboard.tabMenu.<tab>`) + the selected tab (`dashboard.tab.<tab>`, only that key exists then). | User request: smaller viewports |
| 2026-12-02 | docs: UI guidelines §9 top bar = switcher + tabs left, search + settings right, no logo, tabs collapse into a three-dots menu | User approval |
| 2026-12-02 | Workspace feature: `core/workspace` + `services/workspace/WorkspaceStoreService` (owns the open DB + lock; later features get the DB from `workspaceStoreServiceProvider.database`). One workspace open per app instance; opening another opens the new one first, then closes the old one (a failed open keeps the current one) | Later features need the DB; failures must not lose the open workspace |
| 2026-12-02 | Workspace DB: drift **with codegen** (`build_runner`, `*.g.dart` committed, excluded from analyzer + coverage gate); `sqlite3` 3.x native-assets hook bundles SQLite (3.54, FTS5) — no `sqlite3_flutter_libs`. DB runs in a background isolate (`NativeDatabase.createInBackground`), WAL, timestamps stored as ISO-8601 text (`build.yaml`) | Riverpod "no codegen" rule doesn't cover drift; portable, readable DB |
| 2026-12-02 | Workspace identification: `PRAGMA application_id = 0x534A4443` ("SJDC") + `PRAGMA user_version` = schema version; header is checked read-only before drift opens it (foreign DB → `WorkspaceNotFound`, unreadable → `WorkspaceCorrupt`, newer → `WorkspaceSchemaMismatch`) | Never migrate/alter a foreign or newer file |
| 2026-12-02 | Lock: exclusive OS lock on `<ws>/workspace.lock` (file stays; OS drops the lock on crash) + an in-process set (fcntl locks don't conflict within one process on Linux) → `WorkspaceLocked` | Second instance must not open the same workspace |
| 2026-12-02 | New workspace needs an empty or new directory; workspace and inputs must not lie inside each other (both directions, case-insensitive on Windows; checked in domain `WorkspacePaths`); inputs must exist; stored as absolute normalized paths; duplicates ignored | arc42 §8.5 (no self-scanning) |
| 2026-12-02 | New `AppException`s: `WorkspaceNotFound`, `WorkspaceCorrupt`, `WorkspaceDirectoryNotEmpty`, `WorkspaceOverlapsInput`, `InputNotFound`; `SqliteException` SQLITE_FULL → `StorageFull` | Distinct, localized messages |
| 2026-12-02 | Recent workspaces (max 10, most recent first) in shared_preferences key `workspace.recent` (JSON); malformed data ignored. No auto-reopen of the last workspace on start | App-level, not workspace data |
| 2026-12-02 | Native file/folder dialogs via `file_selector`, wrapped as `PathPicker` + `pathPickerProvider` in **presentation** (`presentation/common/pickers/`), overridden in widget tests | Dialogs are a UI concern (like `showDialog`); presentation may not import services |
| 2026-12-02 | Workspace actions report errors to the caller: after awaiting a `WorkspaceNotifier` action, the caller checks `hasError` (dashboard → SnackBar, create dialog → inline `AppErrorView`, dialog stays open) | No double reporting; dialog keeps the user's input |
| 2026-12-02 | docs: feature list F10 → in progress (F10.1 done pending scan); arc42 §8.1 new workspace exceptions, §8.5 no input inside the workspace, §5.3 `workspace.lock` + DB identification | User approval |
| 2026-12-02 | Workspace UI: switcher = `MenuAnchor` (New `Ctrl+N`, Open `Ctrl+O`, recent, Close); no workspace → empty state with New/Open + recent list (overview); open → overview header (input count, created date, *Add inputs* menu) + inputs list; other tabs "Nothing to show yet". Search stays disabled until the scan/search features (tooltip explains why) | UI guidelines §6/§9 |
| 2026-12-02 | Scan (F1) = inventory only, no extraction: `services/scan/ArchiveScanner` walks inputs (links skipped), detects by magic bytes (`PK\3\4`, `JM\1\0`, `CAFEBABE`), hashes every archive (SHA-256), recurses only into the **first** occurrence of a hash (duplicates = extra location rows), reads class majors from the first 8 bytes of `.class` entries | F1.1–F1.5; dedup avoids rescanning nested content |
| 2026-12-02 | ZIP reader: central directory only, offsets corrected by (actual − declared CD position) → handles jmod header / prefixed stubs; ZIP64; stored + deflate (`RawZLibFilter`); names UTF-8 if flagged or valid UTF-8, else CP437; encrypted/other methods → `ZipUnsupportedException` | Decision "own reader"; interop checked with .NET `Compress-Archive` and bsdtar zips |
| 2026-12-02 | Nested archives ≤ 64 MB scanned in memory, larger ones via temp file in `<ws>/tmp/scan` (deleted after the scan) | Memory bound at scale; temp data stays in the user-chosen workspace, not the system temp dir |
| 2026-12-02 | Findings are aggregated: one per archive and problem type (detail "+N more"), zip-slip one per entry. Kinds: archiveCorrupt, unsupportedArchive, pathTraversal, nestingTooDeep, permissionDenied, inputNotFound → mapped to existing `AppException`s in `ScanRepoImpl.problemOf`; severity in domain `FindingEntity.severityOf` (pathTraversal/nestingTooDeep = warning, rest = error) | A truncated jar would otherwise yield thousands of findings; UI reuses `appExceptionMessage` |
| 2026-12-02 | Scan job: isolate via `Isolate.spawn`, cooperative cancel (scanner yields every 30 ms and checks a flag) + kill after 2 s; result sent with `Isolate.exit`; results written **once at the end** in one transaction (cancel/failure keeps the old results); results are dropped if the workspace was switched meanwhile. No generic `jobs` module yet — scan-specific `ScanJobNotifier` (cancels on workspace change) | QS10 cancel ≤ 2 s; atomic rescans; YAGNI until a second job exists |
| 2026-12-02 | DB schema **v2**: `archives` (explicit ids, sha256 unique), `archive_class_versions`, `archive_locations` (self-FK parent, display path `file!/entry!/…`, depth), `loose_classes`, `findings` (`source` = job, rescan deletes only `scan`), meta `lastScanAt`; migration v1→v2 creates the tables | F1 inventory; findings table shared with later jobs |
| 2026-12-02 | Overview after a scan: stat cards (archives/unique, classes/Java versions, max nesting/limit, findings errors·warnings), largest archives (top 5 by classes), classes-by-Java-version bar chart, latest findings (top 5), inputs; job card with progress/elapsed/current file/cancel; *Scan*/*Rescan* + *Add inputs* disabled while scanning. Other tabs say "not available yet" once scanned | UI guidelines §9 / mockup 3 |
| 2026-12-02 | `StatusTheme` theme extension (success/warning/danger/chartBar); light warning `#B26A00` (amber has 2.0:1 on white), dark chart bar `#7D93B5` (mockup `#5A6E8F` only 2.8:1) | WCAG 1.4.11 ≥ 3:1 for icons/marks |
| 2026-12-02 | docs: feature list F1 → done, F10.1 done; arc42 §5.3 `tmp/` folder, §5.2 `jobs` deferred until a second job | User approval |
| 2026-12-02 | `crypto` added as a direct dependency (SHA-256; Dart team package, no network). Riverpod 3 auto-retries failed providers → test fakes that must keep failing use a persistent flag (`FakeScanRepo.failSummary`) | — |
| 2026-12-02 | Extraction (F2) is an **explicit** job (*Extract* on the overview), not automatic after a scan; **incremental**: only archives whose SHA-256 isn't extracted yet are written, so reruns/rescans only add what's new; results stored **per archive** as it finishes (cancel keeps finished ones). Scan and extraction never run at the same time (UI disables, `ExtractionJobNotifier` refuses while scanning) | R2 (AV/disk cost) argues against implicit writes; rescans must not redo 1M files |
| 2026-12-02 | Extracted folder = `<ws>/extracted/<sha256>/` (not `<archive-id>`: ids are reassigned by every rescan). Nested archives are read from their parent's **extracted** file (parents first, by depth) — no temp copies. Folders not in `extracted_archives` are deleted at the start of a run; source SHA-256 is re-checked (changed → `archiveChanged` finding, archive stays pending) | Stable across rescans; dedup for free |
| 2026-12-02 | On-disk escaping (`services/extraction/DiskNameAllocator`): percent-encode `<>:"\|?*\\`, controls, `%`; `%2E`/`%20` for trailing dot/space and `.`/`..` segments; `%_` empty segment; first letter of Windows device names (`%43ON.class`); case-insensitive collisions + file/dir clashes + duplicates → `%~N` before the extension, dirs differing only in case share the first spelling; segments > 240 UTF-8 bytes → prefix + `%#<crc32-hex>` + ext. Same result on every OS. `extracted_entries.disk_path` is NULL when equal to the name | Portable workspaces (QS2/QS3); mapping in DB is the source of truth |
| 2026-12-02 | `\\?\` prefix via `LongPath.of` on **every** extraction path on Windows (Dart writes long paths natively but listing/recursive delete fail) | Verified on this machine |
| 2026-12-02 | Zip-slip, encrypted and unsupported entries are **skipped** during extraction (scan already reported them) but counted in `problem_count`; CRC/size mismatch keeps the bytes as read (`verified = false`) + `checksumMismatch` finding; write failure → `writeFailed`; disk full aborts the run (`ExceptionMapper.isDiskFull`) | Fidelity: never "fix" bytes; no duplicate findings |
| 2026-12-02 | DB schema **v3**: `extracted_archives` (PK sha256: file/byte/problem counts, time), `extracted_entries` (name, disk_path, is_directory, size, crc32, verified; index (archive_sha256, name)), `findings.archive_sha256` (extraction findings replaced per archive; findings of archives no longer in the inventory deleted by rescan/extraction) | F2.3 mapping; survives rescans |
| 2026-12-02 | Finding kinds moved to shared `services/workspace/finding_kind_in.dart` (`FindingKindIn`, re-exported by `scan_in.dart`); new kinds checksumMismatch/archiveChanged/writeFailed → new `AppException`s `ChecksumMismatch`, `ArchiveChanged` (warning), `EntryWriteFailed` | Findings table is shared by all jobs |
| 2026-12-02 | Generic isolate plumbing `services/jobs/runIsolateJob` (cooperative cancel + 2 s kill, messages, original error object rethrown) used by scan + extraction runners. **Isolate bodies must be built in a static function** (a closure in the caller captures its non-sendable callbacks). Job ViewModels stay per feature. UI: generic `JobCard` (keys `<job>` / `<job>.cancel`) | arc42 §5.2 "extract `jobs` once a second job exists" |
| 2026-12-02 | docs: feature list F2 → in progress (F2.1–F2.3 done, F2.4 open until tree/export); arc42 §5.3 `extracted/<sha256>/`, §5.2 `jobs` = `services/jobs` runner, §8.1 new extraction exceptions | User approval |
| 2026-12-02 | Overview header on windows < 760 px: *Add inputs* / *Extract* collapse to icon buttons (label in tooltip). Riverpod 3 pauses un-listened providers → tests of providers that depend on other providers must `container.listen` them | Narrow-window overflow; test pitfall |
| 2026-12-02 | `docs/TODO.md` = open-work tracker, maintained by Claude without approval (exception to rule 2); `feature-list.md` stays the approved scope | User request |
| 2026-12-02 | "Offline" label removed from the status bar; docs: UI guidelines §9 status bar = workspace path only | User decision: read like a connectivity status; the offline guarantee stays in docs + architecture test |
| 2026-12-02 | Inspect (F3) reads archives **in place**, never copies or modifies inputs: `services/inspection/InspectionService` resolves an archive (by SHA-256) to its input file, else the parent's extracted copy, else the nested chain from the shallowest location (`ArchiveOpener`; nested > 64 MB via `<ws>/tmp/inspect`, deleted after the read). One-shot reads run in `Isolate.run` (task closures built in static functions). Entry reads cut off at 16 MiB, class files up to 64 MiB. Unknown SHA-256 or changed input → `ArchiveChanged` (message made generic: "changed since the last scan, rescan") | Works without extraction; same fidelity rules as F2 |
| 2026-12-02 | Own class-file parser `services/classfile/ClassFileParser` (JVMS §4: every constant-pool tag, modified UTF-8, `Code` sub-attributes); unparsable → new `AppException` `ClassFileCorrupt(entryPath)`. Outline = `domain/ClassOutline` (Java-like declarations from descriptors, erased types; synthetic members hidden) | No Java needed for F3.2; ASM stays in the bridge (F4) |
| 2026-12-02 | DB schema **v4**: `archives.group_id/artifact_id/version/multi_release/signed` filled by the scan (`ArchiveMetadata`: GAV from `pom.properties` — single candidate, else the one matching the file name, else none); scan findings now carry `archive_sha256` (per-archive finding counts). Workspaces scanned with v3 show "–" until rescanned | Archives list needs GAV/flags for ~5k archives without reading them |
| 2026-12-02 | Archives tab = `presentation/archives/`: `ArchivesPage` shows `ArchiveListView` or the last of a `List<ArchivesRoute>` (detail / class view / entry view) with back link + breadcrumb (prefixes that are workspace archives are clickable). The stack is **local state of `DashboardScreen`** (overview *Largest archives* rows open a detail, *Show all* opens the list), reset on workspace switch or rescan. List is loaded fully (`archiveListProvider`, ~5k rows) and filtered in memory (`domain/ArchiveListing` + `ArchiveListQuery`: nested tree / flat sortable, facets type · Java · status shown ≥ 980 px). Class view: tree hidden < 760 px, info panel < 1100 px | No router needed for in-tab drill-down; other tabs can open archives later |
| 2026-12-02 | Shared widgets in `presentation/common/widgets/`: `HexView` (virtualized, 16 B/line), `CopyButton`, `MiddleEllipsisText`, `FindingRow` (also used by *Latest findings*), `ArchiveKindBadge`. Domain class `ArchiveListing` (not `ArchiveListView`: that name is the widget) | Reuse across d1–d6 |
| 2026-12-02 | docs: feature list F3 → done, F2.4 UI part done (export open); arc42 §5.3 `tmp/inspect`, §8.1 `ClassFileCorrupt` | User gave full permission for F3 ("implement the whole thing full permission") |
| 2026-12-02 | Edit files with the Edit tool or Git-Bash `sed`, **never** PowerShell `Get-Content`/`Set-Content` round trips (5.1 reads UTF-8 without BOM as ANSI → mojibake, writes a BOM) | Corrupted `–`/`…`/`§` once |
| 2026-12-02 | Third-party bridge jars **vendored** in `app/assets/bridge/lib/` (verified against Maven Central SHA-1), notices in `app/assets/bridge/THIRD_PARTY_NOTICES.txt`. SHA-256: vineflower-1.12.0 `1dfcfe97…548b9d`, cfr-0.152 `f686e8f3…8765b2`, asm-9.11.1 `ae4e6e10…fb566c`, asm-commons-9.11.1 `6a5095ec…bfa661`, asm-tree-9.11.1 `2b15c3c1…83154a`. Upgrades: replace jar + notice + this row | User decision; no network at build or run time |
| 2026-12-02 | Bridge = `bridge/src/com/seclous/jdecompiler/bridge/*.java` → `app/assets/bridge/sjd-bridge.jar` (built by `tool/build_bridge.dart`, **committed**; reproducible `--date`). `Launcher` compiled `--release 8` so old JVMs print `{"event":"error","error":"javaTooOld",…}` + exit 3 (→ `JavaTooOld`); the rest `--release 17`. Protocol: JSON lines, ready event `{"event":"ready","protocol":1,…}`, ops `libraries` / `decompile` (classes base64) / `shutdown`; stdout reserved for protocol (System.out → stderr); worker thread with 512 MB stack; exits on stdin EOF | One JVM for all requests (F4.6); clean old-Java error |
| 2026-12-02 | Java detection (`services/java/JavaRuntimeService`): configured path (home, `bin/` or executable) is the **only** candidate when set; otherwise `JAVA_HOME` then each `PATH` entry, first ≥ 17 wins, else `JavaTooOld` for the first found, else `JavaNotFound`. Results cached per configured path, failures not cached. Setting `settings.javaPath` (shared_preferences) edited in Settings (path, Browse, Apply, Reset, Detect again) and from the Source view's Java prompt | F4.1; user asked for a settings field for the JDK/JRE path |
| 2026-12-02 | Timeouts on the **Dart side** (`BridgeProcessClient`): 30 s per decompile (`DecompilationLimits.timeout`) → kill + restart the JVM (Vineflower can't be interrupted), then CFR, then placeholder + `decompilerFailed` / `decompilerTimeout` finding (source `decompile`). One request per JVM at a time; cancel removes a queued request or kills the JVM running it. JVM restarts when the Java executable changes | F4.5; QS10 cancel |
| 2026-12-02 | Decompiled sources stored in the workspace DB (schema **v5**: `decompiled_classes` PK (archive_sha256, entry_name) with engine/source/error; `decompiled_archives` per finished batch archive), not as files under `decompiled/` (arc42 §5.3). Nested classes (`A$B`) are decompiled with their top-level class (shortest existing `$`-prefix, `ClassGroups`) and cached under it. Library context = all file-addressable archives with classes except jmods (inputs + extracted nested), JDK classes from the bridge's platform class loader; set re-sent when its key (ws path · last scan · extracted count) changes | Fewer files (AV/disk, R2); one row per class; correct imports for Vineflower (F4.4) |
| 2026-12-02 | New `AppException` `DecompilerUnavailable` (bridge can't start: missing jar / java not runnable) — shown with the Java prompt like `JavaNotFound`/`JavaTooOld` | Distinct message |
| 2026-12-02 | Tests needing a real JVM are tagged `java` (`dart_test.yaml`, 3× timeout) and skip without one; `test/helpers/test_java.dart` finds a modern (≥ 17) and an old (< 17) Java via `SJD_TEST_JAVA_HOME` / `SJD_TEST_OLD_JAVA_HOME` or the usual install folders (`release` file). Old-Java tests check both detection and the bridge launcher refuse < 17. Fixture jars + sources in `test/fixtures/decompile/` (compiled `--release 17`). `defaultTestOverrides([prefs, java, decompilation])` also fakes Java detection and decompilation (real detection would start processes in widget tests). Provider tests that expect errors use `ProviderContainer.test(retry: (_, _) => null)` | User asked for < 17 tests; deterministic widget tests |
| 2026-12-02 | Dev machine: JDK 21 at `C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot` (not on PATH), JRE 11 at `…\jre-11.0.33.10001-hotspot` (installed via winget for the < 17 tests; on the machine PATH) | Needed to build the bridge and run `java` tests |
| 2026-12-02 | docs: feature list F4 → done (F3.3 class view now outline · source · hex); arc42 §5.3 decompiled sources in `workspace.db` instead of `decompiled/`; §8.1 `DecompilerUnavailable` | User approval |
| 2026-12-02 | Decompile speed: `BridgeProcessClient` = **pool of JVMs**: `batchWorkers` (= logical CPUs / 2, 1–4) slots for batch/background requests **+ 1 slot reserved for interactive** ones; queue order interactive → batch → background; warm slot (same Java + library key) preferred; extra JVMs shut down after 60 s idle; each JVM `-XX:MaxRAMPercentage` = 50 / pool size. `DecompilationService` keeps `DecompilerClient.parallelism` requests in flight per archive (workers share a read-ahead of `batchChunk` groups). **Prefetch**: opening a class (fresh or cached) decompiles the rest of its archive at `background` priority — one archive at a time (opening another moves it), stopped by a batch / workspace switch / close, skipped for archives marked done (`prefetch: false` disables it). Measured on this machine (6 cores): whole 5-jar workspace 2,205 classes 77 s → 44 s with 4 workers; warm bridge alone scales 2.4×; per-JVM JIT warm-up limits the rest. `-XX:TieredStopAtLevel=1` tried and rejected (no gain with 4 workers, 1.7× slower with 1) | User asked for faster decompilation (options 1 + 2) |
| 2026-12-02 | docs: arc42 §4 decompilation strategy = pool of long-lived JVMs (was one JVM) | User approval |
| 2026-12-02 | Resizable side panes: shared `presentation/common/widgets/ResizablePane` (id, side, default/min/max width; drag handle replaces the `Spacing.m` gap, `resizeColumn` cursor, double-click / `Home` resets, focus + ←/→ moves the divider by 16 px; keys `pane.<id>` / `pane.<id>.handle`). Used for `archives.facets` (default 220, min 160), `classView.tree` (260, min 160), `classView.info` (300, min 200); max = 40 % of the available width. Widths persisted app-wide by `core/layout` (`PaneLayoutRepo`, shared_preferences key `layout.paneWidths` = JSON map; malformed ignored; failed save keeps the width for the session); a saved width is only clamped for display, never overwritten. Settings → *Layout* section with *Reset layout* (`settings.layout.reset`, disabled while nothing is saved; `PaneLayoutNotifier.resetAll`, failure → `showAppError`, success → SnackBar) | User asked for horizontally resizable views (especially Archives) and a reset in the settings |
| 2026-12-02 | `integration_test` (SDK package) added; `integration_test/decompile_flow_test.dart` runs the decompile flows (overview batch, archive batch with the overview hidden, source view, tab switching during a batch) on the real Windows engine with semantics on, using the test fakes. Windows "Failed to update ui::AXTree … will not be in the tree and is not the new root" logs (reported by the user after a decompile) could not be reproduced this way: the engine's accessibility bridge only works while an assistive client (UI Automation) is attached. Real app driven via MSAA (`AccessibleObjectFromWindow` on the `FLUTTERVIEW` child; managed UIA only sees the Win32 proxy) with the user's workspace: still no AXTree log. **Root cause found 2026-12-03** (live repro + per-frame semantics trace): Flutter 3.50 framework bug. `OverlayPortal` (Tooltip, MenuAnchor, …) wraps its child in a non-container `Semantics(traversalParentIdentifier:)`; when several of them merge into the same ancestor node, `SemanticsConfiguration.absorb` keeps only the first identifier (`??=`, and `isCompatibleWith` ignores it). The other popups are then dropped from their hit-test parent but grafted nowhere, so the engine gets an orphan node. First seen: overview *Add inputs* (MenuAnchor) + *Extract*/*Decompile* tooltips in one row. After one failure the bridge keeps failing on every update for the rest of the session. TabTip/TextInputHost are the UIA clients that turn semantics on | Investigating the user's AXTree log |
| 2026-12-02 | Class view open-class tabs never scroll/overflow: tabs that don't fit (widths measured with `TextPainter`, w600, fixed 28 px close button) collapse into a trailing three-dots `MenuAnchor` (`classView.tabsMenu`, items `classView.tabMenu.<entryIndex>`, check on the active one, full entry name as tooltip) listing **all** open classes + *Close others* / *left* / *right* / *all* for the active tab; the active tab always stays visible in the strip. Right-click on a tab = context menu (`_ContextMenu`, `MenuAnchor` at the pointer): Close, Close others, to the left, to the right, Close all (keys `classView.tabContext.<action>.<entryIndex>`; empty actions disabled). Bulk close keeps the clicked tab active if the active one was closed | User request: too many open classes made the strip unreadable; bulk close like IDEs |
| 2026-12-02 | Hexagon backdrop from seclous.com (`body.custom-background` GIF, 72 frames) bundled as `app/assets/images/seclous_hexagon_bg.gif` (0 ms frame delays patched to 100 ms = browser behaviour; Flutter would advance them every vsync). `AppBackdrop` (`presentation/common/widgets/`) wraps the dashboard + settings Scaffold bodies: color matrix turns the image into a mask (alpha = strength × (1 − luminance − 0.02), RGB = `BackdropTheme.tint` = text primary), so navy on light / light slate on dark; strengths 1.4 / 2.0 in `Styling`; image blurred (σ 2, `ImageFiltered` inside the color filter) to remove the GIF's aliased outlines and palette-stepped shading (user: "rough hard edges"). Animated GIFs never settle in fake-async tests: decode frames manually with `runAsync` for previews | User request: website background as semi-transparent backdrop |
| 2026-12-03 | **AXTree fix (arc42 §11 TD-1)**: every popup owner gets its own semantics node: `AppTooltip` instead of `Tooltip` (architecture rule), `PopupOwner` (= `Semantics(container: true)`) around each `MenuAnchor` and each `IconButton`/widget with a `tooltip:` (also inside `CopyButton`); nested owners each get their own; tooltips go **around** `MenuItemButton`s, never inside (the item merges its subtree). Screen tests call `tester.expectOverlayPortalsOwnSemanticsNodes()` (`test/helpers/overlay_semantics.dart`: each on-stage `OverlayPortal` State must be the `traversalParentIdentifier` of an unmerged node), including with menus open. docs: arc42 §11 R14 + new *Technical debt* table (TD-1) | User asked for the fix + documentation in arc42 risks/technical debt |
| 2026-12-03 | An explicit `Scrollbar` always gets a `ScrollController` shared with its scroll view (desktop has no implicit `PrimaryScrollController`; without it every mouse-wheel scroll throws "The Scrollbar's ScrollController has no ScrollPosition attached"). Fixed in the class view *Source* tab (`source.scroll`); widget test scrolls with a mouse wheel on `TargetPlatform.windows` | Found while verifying the AXTree fix |
| 2026-12-03 | Project skill `/live-debug`: asks what's wrong, gives the `flutter run … \| Tee-Object` command (debug / `--verbose` / `--profile` / `--release` by symptom) writing `app/build/flutter_run.log`, watches it with a Monitor, dumps the live app via the VM service (`scripts/vm_service_call.dart`), optional temporary per-frame semantics recorder (`scripts/semantics_trace.dart`), test-first fix, live verification, cleanup | User asked to make the AXTree debugging workflow reusable |
| 2026-12-03 | Project skills `new-feature` and `propose-doc-change` removed; only `live-debug` remains. Docs rule unchanged (rule 2: propose, apply after explicit approval); new features follow an existing feature as template. docs: arc42 §10 QS15 no longer mentions `/new-feature` | User decision; QS15 change approved by the user |
| 2026-12-03 | Archive detail: new *Packages* sub-tab (2nd, key `archive.tab.packages`): all packages (multi-release copies excluded, like the overview card), filter, sort by class count (default) or name, virtualized. Overview *Packages* card rows are clickable + *Show all N* button (`archive.packages.showAll`) opens the tab. Clicking a package (card `archive.packages.card.<pkg>` / tab `archive.packages.row.<pkg>`) switches to *Classes* and reveals it: `EntryTreeView.reveal` (`EntryTreeReveal`, compared by identity) clears the filter, expands, highlights and scrolls the folder to the top; keys via `EntryTree.packageKey`. `ArchiveDetailView` is now stateful with its own `TabController`. docs: UI guidelines §9 archive detail sub-tabs incl. *Packages* | User request: browse all packages and jump to a package on click; doc change approved by the user |
| 2026-12-03 | Xref index (F6.1) = **explicit, incremental** job (overview *Index*, also *Build index* in empty states), like extraction: only SHA-256s not in `indexed_archives` are read; each archive stored in its own transaction as it finishes (cancel keeps finished ones); stale archives deleted first. Scan and index never run together. Archives are read in place via a **plan tree** (input → nested children through `ArchiveOpener.openEntry`; > 64 MB via `<ws>/tmp/index`), each container opened once. Unreadable archive → stored indexed with 0 classes; changed input → `archiveChanged` finding, stays pending; unparsable class → `classFileCorrupt` finding (source `index`) | Same rules as F2; rescans don't redo 1M classes |
| 2026-12-03 | Reference extraction `ClassFileParser.parseReferences`: Class constants (arrays → element type), field/method refs (owner, name, descriptor; self and array owners skipped), types in member-ref/method-type/indy descriptors and in declared fields/methods, annotation types (lenient sub-reader). **Class-level, distinct** per class + target. Multi-release copies and `module-info` skipped; loose `.class` files not indexed | Enough for used-by/deps; keeps rows ~10× below raw refs |
| 2026-12-03 | DB schema **v6**: `indexed_archives`, `xref_names` (interned internal names + `platform` flag), `xref_classes`, `xref_refs` (kind 0 class / 1 field / 2 method, owner/name/descriptor ids), derived `xref_archive_deps` + `xref_unresolved` (recomputed by SQL after every run that changed something). Isolate sends JSON blobs, inserted with `json_each` + temp table `xref_map`. Migration creates **every** schema index `IF NOT EXISTS` after the steps (earlier steps' `createTable` didn't create indexes) | Bulk insert speed; idempotent migrations |
| 2026-12-03 | JDK classes = generated `services/xref/platform_packages.dart` (768 packages of JDK 21 modules + removed Java EE/CORBA/Nashorn; `org/omg/` by prefix) → counted as resolved, never unresolved; `.jmod` inputs still appear as normal archives (Dependencies hides them by default) | No Java needed (TC7) |
| 2026-12-03 | Used-by matches the **literal owner** in the class file (no supertype resolution); member usages by owner + name + descriptor. UI: class view *Usages* sub-tab (target picker: class / member; info-panel members open it), rows open the class (other archive → `ClassViewRoute(entryName:)` pushed); archive detail *Dependencies* sub-tab; **Dependencies tab** = `presentation/dependencies/` (`DependenciesPage`, focus owned by `DashboardScreen`, default = most connected archive; graph = focus + direct/transitive neighbours via `CustomPaint`, matrix ≤ 24 archives, table; edge card lists class references; `UnresolvedCard` for the focus). Overview header buttons collapse to icons when the **measured** labeled width doesn't fit (was fixed 760 px) | F6.2–F6.4, mockup d5; German labels overflowed |
| 2026-12-03 | docs: feature list F6 → done; arc42 §5.2 `xref` row, §5.3 `tmp/index` + xref tables; UI guidelines §9 overview index card, class view *Usages*, Dependencies tab controls | User gave full approval for F6 |
| 2026-12-03 | **Top-level Dependencies tab removed** (supersedes the d5 parts of the rows above): top bar = Overview · Archives · Classes · Findings; archive dependencies only in the archive detail *Dependencies* sub-tab (+ class view *Usages*). Removed with it: `presentation/dependencies/` (graph/matrix/table, focus picker, edge card), overview *Show dependencies* link, archive *Show graph* button, the edge-references query (`loadEdge`), `DependencyGraph` focus/transitive/JDK-hiding logic and their ARB keys. docs: feature list F6.3/F6.4 notes, UI guidelines §9 top bar + Dependencies | User decision: per-archive usages/dependencies are enough |
| 2026-12-03 | Code/text views never wrap: shared `presentation/common/widgets/CodeScrollView` (horizontal `SingleChildScrollView` sized to the widest line, measured with `TextPainter` on the 8 longest lines + 2 em slack, around the vertical view built with the given controller; both `Scrollbar`s explicit, `thumbVisibility: true`, pinned to the viewport via `notificationPredicate` depth, automatic desktop scrollbars off). Used by class view *Source* (`source.hscroll`) and *Outline* (`classView.outline.hscroll`), `HexView` (`hexView.hscroll`), entry *Text* (`entry.textView.hscroll`); the coming *Bytecode* tab must use it too. Mouse wheel = vertical, Shift + wheel / trackpad = horizontal | User request: scroll long lines horizontally; the source view's old nested horizontal scroll had its scrollbar at the end of the content |

## Repository layout

```
app/                Flutter app, package `seclous_jdecompiler` (Flutter 3.50.1 pinned in app/.fvmrc)
  lib/config/       theme.dart (AppTheme, CodeTheme), constants.dart (AppColors, Styling, Spacing), routes.dart
  lib/core/common/  errors/ (AppException, ExceptionMapper, guardExceptions, ErrorReporter, global handlers)
  lib/core/<feat>/  domain/ data/ state/        (existing: settings, layout, workspace, scan, extraction, inspection, java_runtime, decompilation, xref)
  lib/presentation/ common/ (errors, format/formatters, l10n, pickers/path_picker, widgets/: app_backdrop, empty_state_view, hex_view, copy_button,
                    middle_ellipsis_text, finding_row, archive_kind_badge, resizable_pane, build_index_button, code_scroll_view, popup_owner = PopupOwner + AppTooltip) + one folder per screen
                    (dashboard, archives = Archives tab + drill-down, settings, workspace = create dialog)
  lib/services/     storage/ (SharedPreferences client + KeyValueStoreService),
                    workspace/ (drift WorkspaceDatabase + .g.dart, WorkspaceStoreService, FindingKindIn, *In models),
                    zip/ (ByteSource, ZipReader, Crc32, ZipFormatException/ZipUnsupportedException),
                    jobs/ (runIsolateJob: generic background-isolate runner),
                    scan/ (ArchiveScanner, ScanIsolateRunner, ScanService = run + store + summary queries, *In models),
                    extraction/ (ArchiveExtractor, DiskNameAllocator, LongPath, ExtractionIsolateRunner, ExtractionService),
                    classfile/ (ClassFileParser, ClassFileIn), inspection/ (InspectionService, ArchiveOpener, ArchiveMetadata, *In models),
                    java/ (JavaRuntimeService), decompilation/ (DecompilerClient + BridgeProcessClient, BridgeLocator, ClassGroups,
                    DecompilationService = lazy + batch + cache + findings),
                    xref/ (ArchiveIndexer, XrefIsolateRunner, XrefService = index + queries, platform_packages.dart = generated JDK package list)
  assets/bridge/    sjd-bridge.jar (built, committed), lib/ (vendored Vineflower, CFR, ASM), THIRD_PARTY_NOTICES.txt
  assets/images/    seclous_hexagon_bg.gif (backdrop, see AppBackdrop)
  lib/l10n/         app_en.arb (template), app_de.arb, generated/ (gen-l10n output, committed)
  test/             mirrors lib/; helpers/ (pump_app.dart `pumpScreen(..., routes:)`, FakeWorkspaceRepo, FakeScanRepo, FakeExtractionRepo, FakeInspectionRepo, FakeJavaRuntimeRepo, FakeDecompilationRepo, FakeDecompilerClient, FakeXrefRepo, test_java.dart, overlay_semantics.dart (popup-owner semantics check, TD-1),
                    class_file_builder.dart = class-file writer for fixtures,
                    FakePathPicker, zip_builder.dart = independent ZIP writer for fixtures, `crc:` override for corrupt entries); services/scan/scan_fixtures.dart builds the scan input tree; services/inspection/inspection_fixtures.dart the ear → war → jar tree; services/xref/xref_fixtures.dart the xref tree;
                    architecture/ + l10n/ rule tests; services tests use real temp dirs + real SQLite
  integration_test/ decompile_flow_test.dart (desktop smoke tests, fakes)
  tool/             check_coverage.dart (skips *.g.dart), build_bridge.dart
  dart_test.yaml    test tags (`java`)
  build.yaml        drift options
bridge/src/         Java sources of the decompiler bridge (Launcher, Bridge, Json, ClassLookup, LibraryIndex, Vineflower/CfrEngine)
docs/               arc42/, feature-list.md, ui-guidelines.md (all approved; changes only after explicit user approval, rule 2);
                    TODO.md (open work, Claude-maintained, no approval needed)
mockups/            static HTML layout concepts 1–6 (index.html); **3-dashboard.html is the chosen main-window layout**;
                    d1–d6 = accepted drill-down views (Archives, archive detail, class view, Classes, Dependencies, Findings)
README.md           project README (approved doc)
.claude/skills/     live-debug (+ scripts/: semantics_trace.dart, vm_service_call.dart)
```

## Architecture conventions (from reference repo)

- Layout: `lib/config/`, `lib/core/<feature>/{domain,data,state}/`, `lib/presentation/<screen>/` +
  `lib/presentation/common/`, `lib/services/` (low-level I/O clients). New features follow an existing feature as template
  (e.g. `core/decompilation` + `presentation/archives`): domain/data/state/presentation, tests, EN+DE ARB keys.
- `domain/`: pure Dart (no Flutter/Riverpod imports). `abstract interface class XRepo`, entities
  (`final class XEntity`, immutable), use cases (`final class XUseCase` with `call`).
- `data/`: `XRepoImpl implements XRepo` + its `Provider<XRepo>` in the same file; every public method
  body wrapped in `guardExceptions(...)`.
- `state/`: ViewModels as `Notifier`/`AsyncNotifier` + provider; `AsyncValue.guard` for async actions;
  use cases created with `ref.read(repoProvider)` inside the action.
- `services/`: wrappers around external things; service models suffixed `In`. Async-initialized
  singletons: provider throws `UnimplementedError`, overridden in `main.dart` (e.g. `sharedPreferencesProvider`).
- Presentation imports Material from **`package:material_ui/material_ui.dart`**, not `package:flutter/material.dart`
  (Material was decoupled from the framework in Flutter 3.50).
- MaterialApp uses `appLocalizationsDelegates` / `appSupportedLocales`
  (`presentation/common/l10n/app_localizations_delegates.dart`), **not** `AppLocalizations.localizationsDelegates`
  (gen-l10n still emits `flutter_localizations` delegates, which don't serve `material_ui` widgets → missing DE Material strings).
- Strings via `context.l10n.<key>`; ARB keys lowerCamelCase with screen prefix (`settingsThemeLabel`, `commonDismiss`, `error<Type>`).
- Colors/styles only from the theme; code/monospace text via `Theme.of(context).extension<CodeTheme>()!.textStyle`; spacing via `Spacing`.
- Style: `final class` by default, `final` locals, `const` everywhere possible. **No `final` on parameters**
  (Dart 3.14 reports `extraneous_modifier`; deviates from the reference repo). Package imports only; page width 120.

## Exception handling (arc42 §8.1)

- Services throw low-level errors → data layer `guardExceptions` → `ExceptionMapper.map` → sealed `AppException`.
- ViewModels: `AsyncValue.guard`. UI: `AppErrorView` (inline) / `showAppError` (SnackBar), message via
  exhaustive `appExceptionMessage` switch. New subtype ⇒ add ARB keys (EN+DE) + switch case + test list entry
  in `test/presentation/common/errors/app_exception_message_test.dart`.
- Unhandled errors: `installGlobalErrorHandlers` (main.dart) → `ErrorReporter` → SnackBar in `app.dart`.

## Open questions

- **GitHub CI / branching / release workflow**: deferred by user (2026-12-02) to a later stage.

## Domain notes (from initial brief)

- Archive detection by magic bytes `PK\x03\x04`, independent of extension; `.jmod` has a 4-byte header.
- Recurse into nested archives (EAR → WAR/JAR, `WEB-INF/lib`, `BOOT-INF/lib`, `META-INF/versions/<N>`).
- Output mirrors nesting: `app.ear!/web.war!/WEB-INF/lib/core.jar!/…`; one folder per archive.
- Extraction is pure Dart, lossless, never modifies class files, verifies CRC32.
- Decompilation needs a JVM (Vineflower primary, CFR fallback; `javap -c -p` for bytecode).
- Safety: zip-slip rejection, nesting depth ~10, SHA-256 dedup (no zip-bomb limits, see decision log).
- Class file major version at bytes 6–7 (52=Java 8, 61=17, 65=21, 69=25).
- Legal: decompiling third-party code may be license-restricted (EU Software Directive Art. 6).

## Commands

Run from `app/`. `fvm` is installed user-locally at `%LOCALAPPDATA%\fvm-cli\fvm\fvm.exe` on this machine
(not on PATH; in Git Bash: `/c/Users/Seclous/AppData/Local/fvm-cli/fvm/fvm.exe`).

| Task | Command |
|------|---------|
| Install pinned SDK / deps | `fvm install` · `fvm flutter pub get` |
| Regenerate l10n (after ARB edits) | `fvm flutter gen-l10n` |
| Regenerate drift code (after table changes) | `fvm dart run build_runner build` (commit the `*.g.dart`) |
| Format / lint | `fvm dart format .` · `fvm flutter analyze` (must be "No issues found!") |
| Apply automated migrations | `fvm dart fix --apply` |
| Tests + coverage gate | `fvm flutter test --coverage` then `fvm dart run tool/check_coverage.dart` (≥ 80 %) |
| Build the decompiler bridge (after editing `bridge/`; commit the jar) | `fvm dart run tool/build_bridge.dart [--jdk <JDK 17+ home>]` (default: `JAVA_HOME`, then `PATH`) |
| Only the tests that need Java / skip them | `fvm flutter test --tags java` · `--exclude-tags java` |
| Integration (smoke) tests on the real desktop engine | `fvm flutter test integration_test -d windows` (builds the app; `integration_test/decompile_flow_test.dart`) |
| Run app | `fvm flutter run -d windows` / `-d linux` (Windows build needs VS 2022 C++ workload — Build Tools 2022 installed here 2026-12-02); debug exe: `build\windows\x64\runner\Debug\seclous_jdecompiler.exe` |

Definition of done for any change: format + analyze clean, all tests green, coverage gate passes, CLAUDE.md + `docs/TODO.md` updated.
