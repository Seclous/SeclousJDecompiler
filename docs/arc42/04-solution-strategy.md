# 4. Solution Strategy

> Status: **Approved** (2026-12-02)

| Quality goal | Approach |
|--------------|----------|
| Fidelity | Extracted entries are written byte-for-byte and CRC32-verified. Names the filesystem can't represent (case collisions such as `a.class`/`A.class`, reserved names like `CON`, illegal characters, overlong paths) are escaped reversibly; the original↔disk mapping lives in SQLite, and the UI only ever shows original names. Windows uses `\\?\` long paths. Transformations (mappings) only touch in-memory copies |
| Offline | No HTTP client dependency in `pubspec.yaml` (`http`, `dio` etc. are not allowed); a test checks the dependency list |
| Low setup | Everything except decompilation/bytecode is pure Dart. Java is detected automatically and only requested when a decompile is started |
| Scalability | Streaming ZIP reading via the central directory (no full archive in memory); work runs in background **isolates** with batched SQLite writes; a virtualized tree/list UI; decompilation in a long-lived JVM worker |
| Robustness | Every archive/class is processed in its own error boundary; failures become *findings* stored per item and shown in the UI. Decompiler: per-class timeout, then CFR fallback, then a placeholder with the error |
| Maintainability | Layered feature modules (domain/data/state/presentation/services) as in the reference repo, Riverpod DI with test overrides, central exception mapping |

## Key technology decisions

| Topic | Decision |
|-------|----------|
| UI | Flutter desktop, Material 3, reference palette, `ThemeMode.system` + toggle |
| State/DI | Riverpod 3, no codegen |
| DB | SQLite, FTS5 for full-text search. `drift` as typed access layer over `sqlite3` with bundled native libs |
| ZIP reading | Own small central-directory reader on `RandomAccessFile` + `ZLibDecoder(raw: true)` (handles jmod offset, ZIP64, data descriptors, streaming), instead of `package:archive`, which tends to load whole archives |
| Class-file parsing | Own Dart parser for header, constant pool, access flags, super/interfaces and member signatures (xref, class version) |
| Decompilation | A small bundled Java "bridge" jar (built from Java sources in the repo) that hosts Vineflower + CFR in a small pool of long-lived JVMs (parallel batch work, one slot kept for interactive requests), talks JSON-lines over stdin/stdout, keeps library context loaded and applies ProGuard mappings in memory with ASM `ClassRemapper`. Rejected alternative: calling the Vineflower/CFR CLIs per request (JVM startup + context loading on every lazy decompile) |
| Bytecode | `javap -c -p` subprocess, if present |
