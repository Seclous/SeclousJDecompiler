# 3. Context and Scope

> Status: **Approved** (2026-12-02)

## 3.1 Business context

```
                 selects inputs, browses, searches, exports
   ┌────────┐  ─────────────────────────────────────────▶  ┌────────────────────────┐
   │  User  │                                              │   SeclousJDecompiler   │
   └────────┘  ◀─────────────────────────────────────────  │   (Flutter desktop)    │
                 tree, metadata, source, xrefs, reports    └───┬───────┬───────┬────┘
                                                              │       │       │
                   read-only                    read/write    │       │       │  spawns process
        ┌──────────────────────┐   ◀──────────────────────────┘       │       └──────────▶ ┌──────────────────────┐
        │ Input files / dirs   │                                       │                    │ Java ≥ 17 (user's)   │
        │ (jar/war/ear/zip/…)  │                 ┌─────────────────────▼──────┐             │ + bundled Vineflower │
        └──────────────────────┘                 │ Workspace dir              │             │   / CFR, javap (opt.)│
                                                 │ extracted files, sources,  │             └──────────────────────┘
        ┌──────────────────────┐   read-only     │ SQLite db, logs            │
        │ mapping.txt (opt.)   │  ─────────────▶ └────────────────────────────┘
        └──────────────────────┘
```

| Partner | Input to the app | Output from the app |
|---------|------------------|---------------------|
| User | Input paths, workspace location, Java path, mapping files, search queries, settings | Archive tree, metadata, decompiled source, bytecode, xrefs, inventory export |
| Input files/dirs | Archives and loose `.class` files (**read only, never modified**) | – |
| Workspace dir | Previous scan state (reopen) | Extracted entries, decompiled sources, SQLite DB, logs, exports |
| Java runtime | Version info, decompiler/`javap` output | Class bytes + library context for decompilation |
| Mapping file | ProGuard/R8 `mapping.txt` | – |

There is **no** network partner (TC3).

## 3.2 Scope

**In scope (MVP)**

- Recursive discovery in files/dirs; archive detection by magic bytes; `.jmod` header handling
- Nested archives: EAR → WAR/JAR, `WEB-INF/classes`, `WEB-INF/lib`, `BOOT-INF/classes`, `BOOT-INF/lib`, `META-INF/versions/<N>`
- Lossless extraction into a workspace, with reversible escaping for names the filesystem can't hold
- Archive and class inspection, xref index, search, inventory export (JSON/CSV)
- Decompilation (Vineflower → CFR fallback), bytecode view (`javap` if available)
- ProGuard/R8 mapping support
- Light/dark theme, EN/DE localization

**Out of scope**

- Any network functionality (sources-jar lookup, update checks, Maven Central/Nexus)
- Server, web or CLI variants
- Zip-bomb protection (archives are assumed benign, see Risks)
- Modifying, recompiling or repackaging classes/archives
- Dalvik/DEX decompilation (APKs are scanned as ZIP, but `.dex` content isn't decompiled)
- Bundling or downloading a JRE
- macOS, mobile, web
- Archive diff (backlog)
