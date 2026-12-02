# TODO

> **Maintained by Claude.** Unlike the rest of `docs/`, this file is updated without prior approval
> whenever a feature is started, finished or re-scoped. Source of truth for scope and IDs is
> [`feature-list.md`](feature-list.md); this file only tracks what is still open.
>
> Last updated: 2026-12-02

## Done

- F1 Scan
- F2.1–F2.3 Extract (byte-identical extraction, CRC32 verification, reversible name escaping)
- F10.1 Workspaces (create/open/close/switch, inputs, recent list, lock, reopen without rescan)
- Dashboard frame + Overview tab
- F3 Inspect: archive details (F3.1), class details (F3.2), hex/text entry view (F3.3)
- F4 Decompile (Java ≥ 17): Java detection + settings/prompt (F4.1), lazy cached decompile (F4.2), batch job per archive / workspace (F4.3), library context (F4.4), 30 s timeout → CFR → placeholder + finding (F4.5), long-lived JVM bridge (F4.6)
- UI: Archives tab (d1), archive detail (d2, incl. *Decompile archive*), class view (d3: outline · source · hex; bytecode waits for F5.2)
- UI: resizable side panes (Archives facets, class-view tree + info panel), widths remembered

## Open — MVP

- [ ] **F2.4** Original names/archive paths in the UI and exports — UI done (archives list, detail, trees, breadcrumbs); exports wait for F8.
- [ ] **F5 Code viewer**
  - [ ] F5.1 Read-only Java source with syntax highlighting (light/dark)
  - [ ] F5.2 Bytecode tab via `javap -c -p` (hidden without a JDK)
  - [ ] F5.3 Clickable type references (needs F6)
- [ ] **F6 Cross-reference index** (no Java)
  - [ ] F6.1 Index from constant pools
  - [ ] F6.2 "Used by" for classes, methods, fields
  - [ ] F6.3 Archive-to-archive dependencies
  - [ ] F6.4 Unresolved references
- [ ] **F7 Search** (global search box is still disabled)
  - [ ] F7.1 Class/member name search (≤ 200 ms on 1M classes)
  - [ ] F7.2 Full-text search over decompiled sources (FTS5)
  - [ ] F7.3 String-constant search
- [ ] **F8 Inventory export** — JSON + CSV
- [ ] **F9 ProGuard/R8 mappings**
  - [ ] F9.1 Load `mapping.txt` per workspace or per archive
  - [ ] F9.2 Deobfuscated names in tree, details, xrefs
  - [ ] F9.3 Decompile with mappings applied (in-memory ASM remapping)
- [ ] **F10.2** Verify workspace portability between Windows and Linux
- [ ] **F11 Look & language** — theme, EN/DE and localized errors exist; verify and mark done

## Open — UI (drill-down views, `mockups/d1–d6`)

- [ ] Classes tab (d4)
- [ ] Dependencies tab: graph / matrix / table (d5)
- [ ] Findings tab (d6)

### Follow-ups from F3 (d1–d3)

- [ ] Class view: *Bytecode* sub-tab (F5.2); *Source* shows plain text until the code viewer (F5.1)
- [ ] Archive detail: *Uses* / *Used by* (needs F6.3)
- [ ] Archives list facets on windows < 980 px (hidden there today; needs a filter menu)
- [ ] Open an extracted folder in the system file manager
- [ ] Workspaces scanned before DB schema v4 show no GAV / multi-release / signed flags until rescanned

## Backlog

- [ ] B1 Archive diff
- [ ] B3 CI/CD pipeline and release automation (open question, deferred by user)

### Follow-ups from F4

- [ ] Decompiled sources are not yet indexed for full-text search (F7.2) and not exported
- [ ] Bridge jar must be rebuilt (`tool/build_bridge.dart`) and committed after changes under `bridge/`; no CI check yet (B3)
- [ ] The overview's decompilation card doesn't refresh when a background prefetch finishes (only after a batch / retry / reopen)
- [ ] Decompile speed: 4 JVMs give ~1.8× end to end (JIT warm-up per JVM, CPU contention); further options: start the bridge early on workspace open, CDS archive for faster JVM start
- [ ] Windows log spam "Failed to update ui::AXTree … will not be in the tree and is not the new root" after a decompile (user report); reported as consistent with one of the user's workspaces (one EAR, 17 archives, ~3.4k classes). Not reproduced (2026-12-02) with a copy of that workspace in the real debug app, driven through MSAA (which switches the engine's accessibility bridge on): open → scan → extract → decompile (2,120 classes), tab switching during the batch, archive detail, class list, class Source/Hex/Outline, *Decompile archive*; also creating the workspace (New workspace dialog with the native folder/file dialogs, user says the log starts right there). Needs the exact steps, window size/scale and which assistive/UIA client is running
