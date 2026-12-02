# 11. Risks and Technical Debt

> Status: **Approved** (2026-12-02)

| ID | Risk | Impact | Mitigation |
|----|------|--------|------------|
| R1 | **No zip-bomb protection** (decision). A hostile or just huge archive can fill the disk or take hours | Disk full, hung scan | Free-space check before/while extracting, cancellable jobs, `StorageFull` finding. Revisit if the tool is used on untrusted uploads |
| R2 | **Windows Defender / AV** scans every one of ~1M written files | Extraction many times slower | Lazy extraction (index first, write entries on demand/batch), document excluding the workspace from real-time scanning |
| R3 | Case collisions, reserved names, `MAX_PATH` on Windows | Lost or overwritten entries | Reversible escaping + DB mapping, `\\?\` paths, fixtures (QS2) |
| R4 | User Java is a JRE (no `javap`) or < 17 | Bytecode view missing / no decompilation | Detection + clear UI state; documented requirement |
| R5 | Vineflower fails or hangs on pathological/obfuscated classes | Gaps in output | Timeout + CFR fallback + placeholder with error |
| R6 | JVM memory with ~5k context jars | Worker OOM | Configurable `-Xmx`, context limited to the archive's dependency closure from the xref index |
| R7 | Flutter desktop: tree/list of 1M nodes, text rendering of huge sources | Jank, memory | Virtualized lazy tree from DB, paging; code viewer package choice validated by a spike |
| R8 | SQLite write throughput / FTS index size at 1M classes | Slow scans, big workspaces | Batched transactions, WAL mode, FTS only over decompiled sources (on demand) |
| R9 | Applying ProGuard mappings inside decompiled output | Wrong/partial renaming | Remap bytecode in memory before decompiling (ASM) instead of text replacement |
| R10 | **Legal**: decompiling third-party code may be restricted by license (EU Software Directive Art. 6) | Misuse | Documented in the user docs (decision: no in-app dialog) |
| R11 | Obfuscated jars stay hard to read without a mapping file | Limited usefulness | Mapping support (F9); documented |
| R12 | No bundled JRE and no network | Users must install Java themselves | Clear guidance in UI + docs |
| R13 | Undecided items (UI layout, CI/release workflow) | Rework | Tracked as open questions in `CLAUDE.md` |
