# 12. Glossary

> Status: **Approved** (2026-12-02)

| Term | Definition |
|------|------------|
| **Archive** | Any file starting with the ZIP local-file-header magic `PK\x03\x04` (after an optional known header such as the 4-byte `.jmod` prefix), regardless of extension: JAR, WAR, EAR, ZIP, AAR, JMOD, … |
| **Nested archive** | An archive stored as an entry inside another archive (e.g. a JAR in `WEB-INF/lib` of a WAR inside an EAR) |
| **Archive path** | Unique location of an entry across nesting levels, written with `!/` separators: `app.ear!/web.war!/WEB-INF/lib/core.jar!/com/acme/Foo.class` |
| **Entry** | A single file or directory record inside an archive |
| **JAR / WAR / EAR** | Java Archive / Web Application Archive / Enterprise Application Archive |
| **Fat jar** | A self-contained executable jar with nested libraries, e.g. Spring Boot (`BOOT-INF/classes`, `BOOT-INF/lib`) |
| **Multi-release JAR** | A JAR with version-specific classes under `META-INF/versions/<N>/` |
| **JMOD** | JDK module packaging format; a ZIP with a 4-byte `JM` header |
| **Class file** | Compiled JVM bytecode (`.class`), magic `0xCAFEBABE` |
| **Major version** | Bytes 6–7 of a class file; maps to the Java release (52 = 8, 61 = 17, 65 = 21, 69 = 25) |
| **Constant pool** | Table in a class file holding referenced classes, methods, fields and literals; the source for the xref index |
| **Extraction** | Lossless copy of archive entries to disk (`.jar → .class`); no Java needed |
| **Decompilation** | Reconstruction of Java source from bytecode (`.class → .java`); lossy (no comments, local names only if stored); needs Java |
| **Disassembly** | Human-readable bytecode listing via `javap -c -p` |
| **Vineflower** | Primary decompiler (Fernflower fork), Apache-2.0, needs Java ≥ 17 |
| **CFR** | Fallback decompiler, MIT |
| **Context libraries** | Other archives passed to the decompiler (`-e=lib.jar`) to improve type resolution |
| **Workspace** | User-chosen directory holding extracted files, decompiled sources, the SQLite DB, logs and exports of one analysis |
| **Inventory** | The list of all discovered archives with location, hashes, metadata and class versions |
| **Xref index** | Cross-reference index built from constant pools: who references which class/method/field |
| **Used by** | Reverse references: all classes referencing a given class/member |
| **Finding** | A per-item problem recorded during a job (corrupt archive, rejected path, decompiler failure, …) |
| **Job** | A long-running, cancellable background task with progress (scan, batch decompile, indexing) |
| **Escaped name** | Reversible on-disk name for an entry whose original name the filesystem can't hold (case collision, reserved, illegal, too long) |
| **Zip slip** | A path-traversal attack where entry names like `../../x` write outside the target directory |
| **Zip bomb** | An archive designed to expand to huge sizes; explicitly not defended against (R1) |
| **Obfuscation** | Renaming classes/members to meaningless names (`a`, `b`, …) |
| **Mapping file** | ProGuard/R8 `mapping.txt` relating obfuscated to original names |
| **GAV** | Maven coordinates groupId:artifactId:version, read from `META-INF/maven/**/pom.properties` |
| **fvm** | Flutter Version Management; pins the Flutter SDK per project |
| **ViewModel** | Riverpod `Notifier`/`AsyncNotifier` exposing UI state to a screen |
| **Repository** | Domain interface (`abstract interface class`) plus data-layer implementation that hides services |
| **Use case** | A single domain operation class with `call()` |
| **Entity** | Immutable domain object (`final class`) |
| **Service** | Low-level adapter for I/O (filesystem, zip, SQLite, processes) |
| **ARB** | Application Resource Bundle; JSON files with localized strings for gen-l10n |
