# Feature List

> Status: **Approved** (2026-12-02)
>
> Status values: `planned` → `in progress` → `done`. IDs match arc42 §1.2 (F1–F12).

## MVP

### F1 Scan · done · no Java
- F1.1 Select one or more files and/or directories as inputs.
- F1.2 Walk directories recursively; detect archives by magic bytes `PK\x03\x04`, independent of file extension.
- F1.3 Detect `.jmod` (4-byte `JM` header) and loose `.class` files (`0xCAFEBABE`).
- F1.4 Recurse into nested archives (EAR → WAR/JAR, `WEB-INF/lib`, `BOOT-INF/lib`, …) up to a nesting depth of 10.
- F1.5 Deduplicate archives by SHA-256; list every location of a duplicate.
- F1.6 Reject zip-slip entry names (`..`, absolute paths, drive letters) and record them as findings.
- F1.7 Corrupt, truncated or encrypted archives produce a finding; the scan continues.
- F1.8 Runs as a background job with progress and cancellation.

### F2 Extract · in progress · no Java
- F2.1 Byte-identical extraction into the workspace, one folder per unique archive. *(Done: explicit, incremental, cancellable job; `extracted/<sha256>/`.)*
- F2.2 CRC32 verification of every entry. *(Done: mismatches keep the bytes as read and become findings.)*
- F2.3 Reversible escaping of names the filesystem can't hold (case collisions, reserved names, illegal characters, long paths); the original↔disk mapping is stored in the DB. *(Done.)*
- F2.4 The UI and exports always show original names and archive paths (`a.ear!/b.war!/…`). *(UI done: archives list, detail, entry trees and breadcrumbs read the archives themselves; open until the export (F8) exists.)*

### F3 Inspect · done · no Java
- F3.1 Archive details: size, entry count, SHA-256, `MANIFEST.MF`, `pom.properties` (GAV), multi-release versions, nesting path.
- F3.2 Class details: major/minor version → Java version, access flags, super class, interfaces, fields and methods.
- F3.3 Raw/hex view of any entry; text view of text entries. *(Done: Archives tab with archive detail, class view (outline · source · bytecode · usages · hex) and entry view; entries over 16 MiB are cut off.)*

### F4 Decompile · done · Java ≥ 17
- F4.1 Detect Java (configured path → `JAVA_HOME` → `PATH`); if it's missing or < 17, ask for a Java home directory and persist it.
- F4.2 Lazy decompilation when a class is opened; results cached in the workspace. *(Done: cached in the workspace DB; nested classes are shown as part of their top-level class.)*
- F4.3 Batch decompilation per archive or for the whole workspace, as a cancellable job.
- F4.4 Vineflower first, with all workspace archives (or the dependency closure) as library context.
- F4.5 Per-class timeout (30 s) → CFR fallback → placeholder with the error as a finding.
- F4.6 Long-lived JVM bridge process (Vineflower + CFR + ASM).

### F5 Code viewer · done
- F5.1 Read-only Java source with syntax highlighting (light/dark). *(Done: own lenient Java tokenizer, line-number gutter, no wrapping; colors from `CodeTheme`, each ≥ 4.5:1.)*
- F5.2 Bytecode view via `javap -c -p` if the configured Java has `javap`; hidden otherwise. *(Done: class view *Bytecode* tab, one `javap` run per class file, highlighted; nested classes have their own.)*
- F5.3 Clickable type references that navigate to the referenced class (via the xref index). *(Done: type names resolved like javac would — imports, own package, nested classes — against the classes the index says the class references; without an index the source header says so. Method and field names are links too: they open the member's *Usages*.)*

### F6 Cross-reference index · done · no Java
- F6.1 Index built from constant pools (Class, Methodref, InterfaceMethodref, Fieldref). *(Done: explicit, incremental "Index" job (per SHA-256, cancellable); also descriptor and annotation types; multi-release copies and loose `.class` files are not indexed.)*
- F6.2 "Used by" for classes, methods and fields. *(Done: class view "Usages" sub-tab, plus the classes a class uses. References count for the owner they were compiled against; no supertype resolution.)*
- F6.3 Dependencies between archives (which archive uses which). *(Done: archive detail "Dependencies" sub-tab; no separate top-level Dependencies tab.)*
- F6.4 Unresolved references: classes referenced but not found in any scanned archive. *(Done: JDK classes count as resolved via a built-in list of platform packages; shown per archive in its "Dependencies" sub-tab.)*

### F7 Search · in progress · no Java
- F7.1 **Search Everywhere / Go to File** (`Ctrl+Shift+F` opens it on *All*, `Ctrl+Shift+N` on *Files*; both work
  everywhere, also inside code views and text fields; `Shift Shift` or the top-bar search box): live popup with tabs
  All · Classes · Members · Files · Archives over the names from the scan and the index (≤ 200 ms on 1M classes); `*`
  wildcard, camel-hump matching (`StrUt` → `StringUtils`), a `/` matches against the path, `Foo:42` opens `Foo` at
  line 42; keyboard only (↑↓, Enter). Every tab can be filtered by a file mask (`*.java, *.xml, !*Test*`) and by an
  archive (optionally with its nested archives), picked from a searchable list; the filters are kept for the session.
  Recent queries: the last 10 per workspace (stored in the workspace), the latest prefilled, the others in a history
  menu. Results can be pinned to a docked panel (one tab per distinct search, no duplicates) with a find bar over the
  results.
- F7.2 ~~Find in Files~~ removed (user decision 2026-12-03): no full-text search UI. The FTS5 trigram index of text
  entries and decompiled sources is still filled by the *Index* job and by decompilation.
- F7.3 String constants and member names from class-file constant pools are indexed for classes that aren't
  decompiled yet (works without Java); no UI while F7.2 is removed.
- F7.4 Find bar inside a source or text view (`Ctrl+F`, `F3` / `Shift+F3`).

### F12 Connection finder · done · no Java
- F12.1 Pick two classes A and B (any archives) and find every chain of class references between them up to
  N hops (default 6, max 12). Both directions are searched, but one is shown at a time: A → … → B, with the number
  of B → A chains and a button that swaps A and B to show them. A swap button between the pickers does the same.
- F12.2 Links are classes; a nested class (`A$1`, `A$Builder`) counts as its outer class. Chains never visit a
  class twice. A hop has one or more **connection types**:
  - explicit (from the bytecode): *Inheritance* (`extends` / `implements`), *Annotation* (annotation types),
    *Type use* (any other class reference: class constants, descriptors, casts, `instanceof`), *Field access*,
    *Method call*;
  - implicit: *Generic type argument* (types named only in `Signature` attributes, e.g. `List<Foo>`),
    *Reflection string* (a string constant that is exactly a qualified class name, dotted or with `/`, e.g.
    `Class.forName("com.acme.Foo")`), *Configuration* (see F12.6), *Possible dispatch* (see F12.5).
- F12.3 A class name that several archives define resolves like the class view's *Usages*: the referencing
  class's own archive if it defines the name, else every archive that defines it. Classes of `.jmod`
  archives (the JDK) are never links.
- F12.4 Results sorted shortest first, at most 1,000 chains (a notice says when more exist); without chains an
  empty state says so. Shown as a graph or a list (Graph / List switch); each link opens its class view, and each
  hop expands into the uses in the source that make the connection. Needs the index (F6.1).
  Each hop shows its connection types.
- F12.5 *Possible dispatch*: a hop from a supertype S to each class that directly extends or implements S
  (a call on S may run there). A supertype with more than 200 direct subtypes gets no dispatch hops; a notice
  names the skipped supertypes.
- F12.6 *Configuration*: hops read from configuration files in the archives: `META-INF/services/<I>` → I to each
  listed implementation; `ejb-jar.xml` → home / remote / local interface to the `ejb-class`; Spring XML → a bean's
  class to the classes of the beans it references (`ref=`, `<ref bean=…>`, constructor arguments) and of its inner
  beans. Not resolved: injection by name / type without XML, component scanning, expression-language references.
  Files that only name classes without a link between two of them (`web.xml` servlet / filter / listener,
  `.properties` values) add no hops.
- F12.7 Filter: a check list of the connection types chooses which ones a search may use; by default every type
  is on. *Possible dispatch* can multiply the chains through common interfaces; turning it off narrows the result. The class view
  *Usages*, archive dependencies and unresolved references keep using only the explicit types.
- F12.8 Red flags: any number of classes can be flagged (from a graph node, by right-clicking a class in the list
  or with the flag button shown next to it while hovered, or from a *Flagged classes* menu with a class picker).
  Chains through a flagged class (or one of its nested classes) are not shown; the result says how many were left
  out. Flags are stored in the workspace and removed in the menu.
- F12.9 Meeting points: a switch shows, instead of the chains, the classes that link to both A and B (*common
  users*) or that both link to (*common dependencies*), each within *Max hops* on each side. A meeting point is
  where the two chains part (their chains share no other class); chains never run through the other class or a
  flagged class. Shown as a graph with A and B in the middle, common users to the left and common dependencies to
  the right, so every link points right, or as a list grouped by kind; each meeting point expands into the hops of
  its two chains. At most 1,000 per kind.

### F8 Inventory export · planned · no Java
- F8.1 Export all archives (archive path, file path, SHA-256, size, class-version range, manifest attributes, GAV, findings) as JSON and CSV.

### F9 ProGuard/R8 mappings · planned
- F9.1 Load a `mapping.txt` per workspace or per archive.
- F9.2 Show deobfuscated names in the tree, details and xrefs.
- F9.3 Decompile with mappings applied (in-memory ASM remapping; originals untouched).

### F10 Workspaces · in progress
- F10.1 Create a workspace (choose a directory and inputs) and reopen it without rescanning. *(Done: create/open/close/switch, inputs, recent list, lock; scan results are stored in the workspace DB and shown again on reopen.)*
- F10.2 The workspace is portable between Windows and Linux.

### F11 Look & language · in progress
- F11.1 Light/dark/system theme, persisted.
- F11.2 English and German UI, persisted language choice (default: system).
- F11.3 Centralized, localized error messages.

## Backlog

- B1 Archive diff (two versions of a jar: added/removed/changed classes, source diff).
- ~~B2 Main-window layout~~ → decided: Dashboard first (see UI guidelines §9).
- B3 CI/CD pipeline and release automation (to be decided).
