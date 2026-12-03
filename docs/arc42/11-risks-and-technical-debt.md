# 11. Risks and Technical Debt

> Status: **Approved** (2026-12-02; R14 + TD-1 added 2026-12-03 on user request)

| ID | Risk | Impact | Mitigation |
|----|------|--------|------------|
| R1 | **No zip-bomb protection** (decision). A hostile or just huge archive can fill the disk or take hours | Disk full, hung scan | Free-space check before/while extracting, cancellable jobs, `StorageFull` finding. Revisit if the tool is used on untrusted uploads |
| R2 | **Windows Defender / AV** scans every one of ~1M written files | Extraction many times slower | Lazy extraction (index first, write entries on demand/batch), document excluding the workspace from real-time scanning |
| R3 | Case collisions, reserved names, `MAX_PATH` on Windows | Lost or overwritten entries | Reversible escaping + DB mapping, `\\?\` paths, fixtures (QS2) |
| R4 | User Java is a JRE (no `javap`) or < 17 | Bytecode view missing / no decompilation | Detection + clear UI state; documented requirement |
| R5 | Vineflower fails or hangs on pathological/obfuscated classes | Gaps in output | Timeout + CFR fallback + placeholder with error |
| R6 | JVM memory with ~5k context jars | Worker OOM | Configurable `-Xmx`, context limited to the archive's dependency closure from the xref index |
| R7 | Flutter desktop: tree/list of 1M nodes, text rendering of huge sources | Jank, memory | Virtualized lazy tree from DB, paging; code viewer package choice validated by a spike |
| R8 | SQLite write throughput / FTS index size at 1M classes | Slow scans, big workspaces | Batched transactions, WAL mode; FTS covers text entries, constant-pool strings and decompiled sources (decompiled only on demand): trigram index size to be measured at 1M classes |
| R9 | Applying ProGuard mappings inside decompiled output | Wrong/partial renaming | Remap bytecode in memory before decompiling (ASM) instead of text replacement |
| R10 | **Legal**: decompiling third-party code may be restricted by license (EU Software Directive Art. 6) | Misuse | Documented in the user docs (decision: no in-app dialog) |
| R11 | Obfuscated jars stay hard to read without a mapping file | Limited usefulness | Mapping support (F9); documented |
| R12 | No bundled JRE and no network | Users must install Java themselves | Clear guidance in UI + docs |
| R13 | Undecided items (CI/release workflow) | Rework | Tracked as open questions in `CLAUDE.md` |
| R14 | A popup owner the TD-1 workaround does not cover (new widget, a state no screen test reaches, a Flutter upgrade changing the merge rules) | Broken Windows accessibility tree for the rest of the session (see TD-1) | `AppTooltip`/`PopupOwner` + architecture rule + semantics check in the screen tests; re-check TD-1 on every Flutter upgrade |

## Technical debt

| ID | Debt | Why it exists | Remove when |
|----|------|---------------|-------------|
| TD-1 | **`PopupOwner` / `AppTooltip` workaround** (`presentation/common/widgets/popup_owner.dart`): every popup owner (`Tooltip`, `MenuAnchor`, `IconButton` with `tooltip`, …) is wrapped in its own `Semantics(container: true)` node; tooltips go *around* `MenuItemButton`s, never inside. Guarded by the architecture rule "presentation uses `AppTooltip`, not `Tooltip`" and by `expectOverlayPortalsOwnSemanticsNodes()` (`test/helpers/overlay_semantics.dart`) in the screen tests | **Flutter 3.50 framework bug.** `OverlayPortal` (used by `Tooltip`, `MenuAnchor`, …) tags its child with `Semantics(traversalParentIdentifier: <its State>)`, so that screen readers read the popup right after its owner instead of at the end of the window. That annotation creates no node of its own: it is merged into the nearest ancestor semantics node, and `SemanticsConfiguration.absorb` keeps only the **first** identifier (`_traversalParentIdentifier ??= …`; `isCompatibleWith` does not compare it). Every other popup owner merged into the same node (e.g. *Add inputs* menu + *Extract* + *Decompile* tooltips in one row, several tooltips in one `Card`) loses its identifier; a popup owner inside a node that merges its descendants (`MenuItemButton`) is never sent at all. When such a popup opens, the framework removes the popup node from its hit-test parent (`#1`, the overlay) but finds no traversal parent to attach it to, and still sends it. The Windows engine (`accessibility_bridge.cc`) rejects the update: *"Failed to update ui::AXTree, error: N will not be in the tree and is not the new root"*, and repeats it on every later semantics update of the session, so assistive technologies see a stale tree. Only visible while a UI Automation client is attached (screen reader, but also Windows' touch keyboard / text input host), which is why it first looked unreproducible. Found 2026-12-03 by a live repro with a per-frame semantics trace (nodes #61/#63 = the disabled *Extract*/*Decompile* tooltips after opening a workspace) | A Flutter release gives the `traversalParentIdentifier` annotation its own node or merges identifiers correctly: remove the `PopupOwner`/`AppTooltip` wrappers and the architecture rule, keep the semantics check as a regression test |
