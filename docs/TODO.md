# TODO

> **Maintained by Claude.** Unlike the rest of `docs/`, this file is updated without prior approval
> whenever a feature is started, finished or re-scoped. Source of truth for scope and IDs is
> [`feature-list.md`](feature-list.md); this file only tracks what is still open.
>
> Last updated: 2026-12-21

## Done

- F1 Scan
- F2.1–F2.3 Extract (byte-identical extraction, CRC32 verification, reversible name escaping)
- F10.1 Workspaces (create/open/close/switch, inputs, recent list, lock, reopen without rescan)
- Dashboard frame + Overview tab
- F3 Inspect: archive details (F3.1), class details (F3.2), hex/text entry view (F3.3)
- F4 Decompile (Java ≥ 17): Java detection + settings/prompt (F4.1), lazy cached decompile (F4.2), batch job per archive / workspace (F4.3), library context (F4.4), 30 s timeout → CFR → placeholder + finding (F4.5), long-lived JVM bridge (F4.6)
- UI: Archives tab (d1), archive detail (d2, incl. *Decompile archive*), class view (d3: outline · source · bytecode · usages · hex)
- UI: archive detail *Packages* tab (all packages, filter, sort) + clickable packages that open them in the *Classes* tab
- UI: resizable side panes (Archives facets, class-view tree + info panel), widths remembered
- UI: class-view package tree *Select opened class* button (crosshair, like IntelliJ's "Select Opened File"): expands the package, scrolls to the active class and flashes its row like a code reveal
- UI: class view info-panel members open their declaration in *Source* (scrolled, flashed, in back / forward; constructors and static initializers too); *Usages* graph user nodes expand into their individual uses like the list rows
- UI: class view package tree shows nested packages (expand / collapse per package, *Expand all* / *Collapse all*); the archive *Classes* tab stays flat
- Fix: Windows "Failed to update ui::AXTree … will not be in the tree" log spam (Flutter 3.50 `OverlayPortal` semantics bug; workaround `PopupOwner`/`AppTooltip`, arc42 §11 TD-1)
- F6 Cross-reference index: incremental *Index* job (F6.1), *Usages* sub-tab in the class view (F6.2), archive *Dependencies* sub-tab (F6.3), unresolved references (F6.4). The top-level Dependencies tab (d5) was dropped by user decision
- UI: navigation history — back / forward (top-bar buttons, Alt+←/→, mouse buttons 4/5) over every view change (issue #7, 2026-12-16): tabs, archive drill-down, archives-list filters / facets / sort, archive-detail sub-tabs + opened package, class-view classes / sub-tabs / usages target / closed tabs, followed code links and usages, entry hex / text, Findings filters + selection (Graph / List and nested / flat are session modes, not history steps); the drill-down has no "← back" link: an *All archives* breadcrumb segment and a click on the selected *Archives* tab return to the archives list
- UI: dependency graphs (default, Graph / List switch) in the archive *Dependencies* sub-tab and the class view *Usages*
- UI: a *Usages* row (list or graph) opens the user class on its *Source* tab, scrolled to the first use of the class / member, line flashed amber (~1.6 s)
- F5 Code viewer: highlighted source with line numbers (F5.1), *Bytecode* tab via `javap -c -p`, only with a JDK (F5.2), clickable type names and method/field names (open their usages) resolved through the xref index (F5.3)
- F7 Search: Search Everywhere / Go to File (Ctrl+Shift+F = *All*, Ctrl+Shift+N = *Files*, both global even inside code views and text fields; Shift Shift, top-bar search; F7.1) with a file-mask and archive filter (± nested) on every tab, kept for the session; class files searched by their decompiled source or, until decompiled, by their string constants + member names (F7.3, index only), find bar in code and text views (Ctrl+F, F3 / Shift+F3; F7.4). FTS5 trigram index (DB schema v9) filled by *Index* + decompilation. Find in Files dialog removed 2026-12-03; full-text search back on 2026-12-21 as the Search Everywhere *Text* tab (decompiled sources, text files, constants of classes not decompiled; match case / words / regex; mask + archive filter as scope; opens the file at the line; pinnable to the results panel)
- UI: Findings tab, labelled *Diagnostics* (d6, in progress): all findings of every job, severity / type / text filters with counts, virtualized table, detail panel (message, path, archive + SHA-256, job + time, technical details) with *Open archive* / *Open class*; overview *Latest findings → Show all*. The Classes tab (d4) was dropped by user decision 2026-12-04
- F12 Connection finder: *Connections* top-level tab — every chain of class references from a start class to a target class (any archives) up to N hops (1–12, default 6), A → D only (swap button), nested classes merged into their outer class, at most 1,000 chains (shortest first, notice when cut), layered graph / chain list (Graph / List), hops expand into their uses in the source, classes open in the class view, inputs + selection in back / forward. Two-sided level-by-level SQL search over the xref index, no schema change
- F12 connection types + filter (2026-12-21): explicit (inheritance, annotation, type use, field, method) and implicit (generic type arguments, reflection strings, configuration files `META-INF/services` / `ejb-jar.xml` / Spring XML, possible dispatch with a 200-subtype cap) connection types, *Connection types* filter menu (defaults: all but dispatch), type labels per hop, dashed implicit edges + edge hover in the graph, implicit hops expand into their source / config-file lines; DB schema v10 (re-index)
- F12 both directions + dispatch on by default (2026-12-21): A → B and B → A sections, swap button and *Defaults* removed, pickers *Class A* / *Class B*. Then swap button back; the *Direction* menu was added and removed again.
- F12 red flags (2026-12-21): flagged classes invalidate the chains through them (red, optional hide), stored per workspace. Then: only A → B shown (B → A counted, *Show* swaps), flagged chains never shown (no red marking / hide toggle). Docs (F12.1 / F12.4 / F12.8, UI §9) approved and applied.
- F12 meeting points (F12.9, 2026-12-21): common users / common dependencies within N hops per side, graph (users left, A / B middle, dependencies right) + list; hover flag button in the chain lists. Docs (F12.8 / F12.9, UI §9) approved and applied. Not measured on SWHQ yet (needs the v10 re-index).

## Open — MVP

- [ ] **F2.4** Original names/archive paths in the UI and exports — UI done (archives list, detail, trees, breadcrumbs); exports wait for F8.
- [ ] **F8 Inventory export** — JSON + CSV
- [ ] **F9 ProGuard/R8 mappings**
  - [ ] F9.1 Load `mapping.txt` per workspace or per archive
  - [ ] F9.2 Deobfuscated names in tree, details, xrefs
  - [ ] F9.3 Decompile with mappings applied (in-memory ASM remapping)
- [ ] **F10.2** Verify workspace portability between Windows and Linux
- [ ] **F11 Look & language** — theme, EN/DE and localized errors exist; verify and mark done

## Open — UI (drill-down views, `mockups/d1–d6`)

- [ ] Findings tab (d6) follow-ups
  - [ ] *Export* (JSON / CSV, with F8)
  - [ ] *Retry failed decompiles* (all / selected decompiler findings)
  - [ ] *Show in file manager* (input files and extracted copies)
  - [ ] Finding count badge on the top-bar tab
  - [ ] *Impact* line (what was skipped / recovered) — needs the jobs to store it
  - [ ] Keyboard navigation in the table (↑↓)

### Follow-ups from F3 (d1–d3)

- [ ] Archives list facets on windows < 980 px (hidden there today; needs a filter menu)
- [ ] Open an extracted folder in the system file manager
- [ ] Workspaces scanned before DB schema v4 show no GAV / multi-release / signed flags until rescanned

## Backlog

### Follow-ups from F12

- [ ] Measure the connection search on a large workspace (~1M classes, hub classes used by 100k+ classes); add a frontier limit / progress if needed
- [ ] *Find connection…* from the class view (start = the open class) and from a Search Everywhere hit
- [ ] Highlight a chain in the graph by clicking it (today: select it in the list)
- [ ] Measure the typed search (dispatch, config links) on the SWHQ workspace after its v10 re-index
- [ ] Reflection hops: the hop expansion finds uses by simple class name, so a qualified name inside a string literal may show "no use found"; locate string literals too
- [ ] Config files that only name entry points (`web.xml` servlets / filters / listeners, `.properties`) give no hops; would need a config file as start point

- [ ] B1 Archive diff
- [x] B3 CI/CD pipeline and release automation — GitHub Actions `ci.yml` (PRs) + `release.yml` (tags), 2026-12-04; not yet run on GitHub

### Follow-ups from the *Text* search tab

- [ ] Docs: feature list F7.2 / F7.3, UI guidelines §9 Search Everywhere (Text tab, pinned Text results), arc42 §1 F7 still say "no full-text search UI" (proposal pending approval)
- [ ] Classes not decompiled are only searched by their constants: offer *Decompile* from the status line
- [ ] Global shortcut for the *Text* tab (today: Tab cycling or a click)

### Follow-ups from F5

- [ ] Very large sources (≳ 20k lines) are laid out as one paragraph (tokenizing + link resolution measured ~80 ms each for 20k lines; layout not measured on the real engine) — virtualize by line if it shows
- [ ] Links cover classes and members of scanned archives only (JDK classes/methods aren't clickable unless a `.jmod` is an input); member uses are matched by name against what the class references (no receiver type inference: same-named members on several classes give a menu); inherited methods called unqualified aren't linked (self references only cover the class's own members, not inherited ones); declarations of nested classes' members aren't linked. Uses of the class's own members jump to their declaration (in back / forward); unqualified uses of own fields (`count++`) aren't linked (locals / parameters may shadow them). Individual uses (*Usages* row expanded, source step bar) are located in the decompiled source by name/links; the row count is from bytecode, so both can differ (e.g. synthetic accessors, inlined constants)
- [ ] Clicking a nested class opens its own tab, which shows the same (top-level) source; no scroll to the declaration yet
- [ ] Outline and entry text views are not highlighted (Outline could reuse the Java tokenizer)

### Follow-ups from F6

- [ ] Loose `.class` files (outside archives) and multi-release copies (`META-INF/versions/N`) are not indexed
- [ ] "Used by" matches the owner a reference was compiled against; calls through a subclass or interface don't count for the declaring class (no hierarchy resolution)
- [ ] Archive dependencies and unresolved classes are recomputed for the whole workspace after every index run (fine for the fixtures; measure at 5k archives / 1M classes)

### Follow-ups from F4

- [ ] Decompiled sources are not exported
- [ ] Bridge jar must be rebuilt (`tool/build_bridge.dart`) and committed after changes under `bridge/`; no CI check yet (CI does not rebuild it)
- [ ] The overview's decompilation card doesn't refresh when a background prefetch finishes (only after a batch / retry / reopen)
- [ ] Decompile speed: 4 JVMs give ~1.8× end to end (JIT warm-up per JVM, CPU contention); further options: start the bridge early on workspace open, CDS archive for faster JVM start
- [ ] TD-1: report the `OverlayPortal` semantics bug (dropped `traversalParentIdentifier` when popup owners share a node) to Flutter with a minimal repro; remove the `PopupOwner`/`AppTooltip` workaround once a fixed Flutter is pinned (arc42 §11)

### Follow-ups from F7

- [ ] Measure the trigram index (size, Index run time, name search ≤ 200 ms) at 5k archives / 1M classes (arc42 R8)
- [ ] Search Everywhere filters (mask, archive) are kept for the session only (not persisted)
- [ ] Path globs in masks: `*` stays within one folder, no `**`
- [ ] Search Everywhere has no *Text* tab (full-text search has no UI since the Find in Files dialog was removed)
- [x] Recent queries (issue #9): latest query prefilled, last 10 per workspace in a history menu; pinned results panel (2026-12-16)
- [ ] Pinned results panel: no "edit search" from a tab, tabs scroll instead of collapsing into a menu, not kept across restarts, no real OS window (Flutter stable has no multi-window API)
- [ ] Masks filter archives by their file name too: a mask like `*.java` hides archive hits on *All*

### Follow-ups from the navigation history

- [ ] Scroll positions of code views (Source, Outline, Bytecode, Hex) and the *Usages* lists are kept per class + sub-tab (also on back / forward); other lists (archive list, tree, detail tabs) are not restored yet; a link doesn't scroll to the target declaration yet either
- [ ] Not in the history (deliberately): Graph / List and nested / flat (user decision), tree / row expand-collapse (archives-list expansion is remembered in the current entry), filters and sort **inside** archive-detail sub-tabs (Packages, Files, Classes filter), the pinned search-results panel (its own tabs), pane widths, scroll positions
- [ ] Mouse buttons 4 / 5 verified in widget tests only; check on a real mouse on Windows and Linux
- [ ] UI guidelines §9 doesn't describe the back / forward buttons yet (doc change needs approval)
- [ ] Jump to a use: only the **first** use per class is revealed (the index is class-level, no line numbers); a "next use" step or highlighting all uses could follow. UI guidelines §9 doesn't describe it yet (needs approval)
