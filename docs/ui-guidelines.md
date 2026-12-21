# UI Guidelines

> Status: **Approved** (2026-12-02).

## 1. Principles

1. **Desktop first.** Mouse + keyboard, resizable windows, dense information. No mobile patterns
   (bottom nav bars, giant touch targets, pull-to-refresh).
2. **Never block the UI.** Anything that can take > 100 ms runs as a background job with visible
   progress and a cancel action.
3. **Show original data.** Display original entry names and archive paths (`a.ear!/b.war!/…`), never
   escaped on-disk names.
4. **Errors are information, not crashes.** Per-item problems are findings, shown inline and in a
   findings list. Errors that block an action use the shared error widgets.

## 2. Theme and colors

- Material 3 via the `material_ui` package (import `package:material_ui/material_ui.dart`), built only in `app/lib/config/theme.dart` from `AppColors` in `app/lib/config/constants.dart`
  (reference palette: amber brand `#F5A622`, slate accent `#3A4A63`, navy dark background `#0E1420`).
- Widgets **never** hard-code colors or text styles; use `Theme.of(context).colorScheme` / `textTheme`.
- Semantic colors: success (green), warning (amber), danger (red), always paired with an icon or text,
  never color alone.
- Every screen must work in light **and** dark mode (widget tests run in both).
- Minimum contrast: WCAG AA (4.5:1 for body text, 3:1 for large text and icons).

## 3. Typography

- UI text: the platform default font via the Material text theme.
- Code, bytecode, hashes, archive paths: the **monospace** style from the `CodeTheme` theme extension (`Theme.of(context).extension<CodeTheme>()!.textStyle`).
- Long paths are truncated in the middle (`app.ear!/…/core.jar!/Foo.class`); the full value is shown in a tooltip and is copyable.

## 4. Spacing and sizing

- 4-px grid; use the `Spacing` constants (`xs 4, s 8, m 12, l 16, xl 24, xxl 32`).
- Icons are 16 px in dense lists and trees, 20–24 px in toolbars.
- Lists and trees with potentially thousands of items must be **virtualized**/lazy (`ListView.builder`
  and the like); never build all children at once.

## 5. Text and localization

- All user-visible strings come from ARB (`context.l10n.<key>`); EN is the template, DE must be complete.
- Key naming: lowerCamelCase with a screen prefix, e.g. `settingsThemeLabel`; generic ones use `common…` (`commonDismiss`); errors use `error<Type>` (`errorJavaNotFound`).
- No string concatenation for sentences; use ARB placeholders and plurals.
- Numbers, dates and sizes are formatted locale-aware (`intl`).
- Tone: short, neutral, technical. Name the object and the action: "Java 17 or newer is required for decompiling."

## 6. Feedback states

| State | Pattern |
|-------|---------|
| Loading (< 1 s expected) | Inline `CircularProgressIndicator` (small) |
| Long job | Determinate progress (done/total), elapsed time, cancel button |
| Empty | Short explanation + primary action (e.g. "Open workspace") |
| Error (blocking) | `AppErrorView` with localized message, optional details, retry if possible |
| Error (global/unexpected) | SnackBar via `showAppError` |
| Feature unavailable (e.g. no `javap`) | Hide it or disable it with a tooltip explaining why |

## 7. Interaction

- Clickable elements show `SystemMouseCursors.click`; every icon-only button has a tooltip.
- Full keyboard navigation (Tab/arrow keys); visible focus indicators.
- Shortcuts follow platform conventions (`Ctrl+F` find in the open code / text view, `Ctrl+G` go to line in it, `Ctrl+W`
  close tab, `Ctrl+,` settings);
  search follows JetBrains IDEs (`Shift Shift` / `Ctrl+Shift+F` Search Everywhere, `Ctrl+Shift+N` Go to File; both
  `Ctrl+Shift` shortcuts work wherever the focus is).
  Each shortcut is listed in the UI (tooltip or menu).
- Right-click context menus for tree/list items (copy path, copy hash, open in file manager, …).
- Destructive actions (delete a workspace) need confirmation; nothing ever touches input files.

## 8. Components

- Reusable widgets live in `app/lib/presentation/common/widgets/`, take data and callbacks only,
  never read providers, and contain no business logic.
- Screens (`app/lib/presentation/<screen>/`) are `ConsumerWidget`s that watch ViewModels from `core/*/state`.

## 9. Main window

- **Dashboard first** (reference: `mockups/3-dashboard.html`).
- **Top bar:** workspace switcher and top-level tabs *Overview · Archives · Connections · Diagnostics* on the
  left; global search (`Ctrl+Shift+F`, opens *Search Everywhere*) and settings on the right. On narrow windows the tabs collapse into a three-dots menu
  next to the selected tab.
- **Overview (home):** page header with actions (*Add inputs*, *Export inventory*, *Decompile all*); stat cards
  (archives/unique, classes/decompiled, max nesting, findings, Java status); extraction, decompilation and index cards
  (*Index* builds the cross-reference index); classes by Java version; largest archives;
  latest findings; running jobs with progress and cancel; inputs.
- Each card links into its detail tab ("Show all →"); clicking a row drills into the archive or class.
- **Status bar:** workspace path.
- **Drill-down views** (reference: `mockups/d1–d6`), each with an archive-path breadcrumb that starts with *All archives* (opens the archives list; clicking the selected *Archives* tab does the same):
  - **Archives:** nested/flat table of all archives; facets (type, Java version, findings/duplicates/mapped, input);
    columns GAV, classes, Java range, size, SHA-256, locations, decompiled %, findings; multi-select → decompile.
  - **Archive detail:** header with GAV and actions (load mapping, open in file manager, decompile); stat cards;
    sub-tabs Overview · Packages · Classes · Files · Nested archives · Dependencies · Findings (a package, on the
    overview card or in *Packages*, opens it in *Classes*); overview shows packages,
    manifest, identity (SHA-256, pom.properties, multi-release, signed, mapping), locations, depends on / used by.
  - **Class view** (in-page, not a separate window): class tree of the archive; open classes as tabs with
    Outline · Source · Bytecode (only with a JDK) · Usages · Hex, decompiler used + "re-decompile with CFR"; *Source* and
    *Bytecode* are highlighted with line numbers, type names in *Source* open their class, method and field names their *Usages* (needs the index); side panel with class info and
    members (a member opens its *Usages*; one used exactly once opens that use directly). *Usages*: used by (class or picked member) and uses (archive · JDK · unresolved);
    rows open the class, in another archive on top of the drill-down stack; for a member they show how often the class uses it and expand
    into the individual uses (line + text), each opening the class at that use. While a use is open, *Source* shows a step bar (previous / next).
    In *Source* and *Bytecode*, `Ctrl+G` jumps to a line (flashed) as a navigation entry.
  - **Classes** (no top-level tab, by user decision): classes are found via Search Everywhere and browsed per archive.
  - **Dependencies** (no top-level tab, by user decision): shown per archive in the archive detail's *Dependencies*
    sub-tab (depends on / used by with reference counts, unresolved references). Without an index it and the class
    view's *Usages* sub-tab offer *Build index*.
  - **Search Everywhere / Go to File** (popup like JetBrains IDEs): query field, tabs All · Classes · Members · Files ·
    Archives, live results (name + muted archive and path), ↑↓ select, Enter open, Esc close. A filter row on every
    tab: file mask, archive (button opening a searchable, virtualized archive list; *All archives* by default) with
    "include nested", and a clear button. The archive detail's *Search in archive* opens it limited to that archive.
    It opens with the workspace's latest query (selected, so typing replaces it); a subtle history icon in the field
    (`Alt+↓`) lists the last 10 queries + *Clear recent searches*. *Pin results* (footer, `Ctrl+Enter`) moves the
    results into a resizable panel below the pages that stays while browsing: one tab per pinned search (query + × in
    the tab; the same search is never pinned twice, its tab is shown instead), a toolbar under the tabs with a find
    toggle on the left and the search's tab · filters · count, and a find bar like the code viewer's (`Ctrl+F`,
    Enter / `F3`, Esc) that highlights matches in the results and steps through the matching rows.
  - **Connections**: two class pickers (*Class A* / *Class B*, the same search as Search Everywhere's *Classes*)
    with a swap button between them (it exchanges A and B), *Max hops* (1–12),
    *Connection types* and *Find*; the search runs in the background and can be cancelled. The
    result shows A → B (class names, chain count, chains left out by flags, and "B → A: N chains" with a *Show*
    button that swaps the classes) as a layered graph from its start (left) to its target (right) where shared
    links merge, or a list of the chains. Clicking a hop
    expands its uses; clicking a class opens it. A *Connection types* menu button next to *Max hops* (label shows
    "All" or the count of selected types) holds a check list grouped into *Explicit* and *Implicit*, with
    *Select all*. Each hop in the list shows its types as small labels. In the graph, implicit-only
    edges are dashed and hovering an edge lists its types. Expanding an implicit hop shows where it comes from: the
    string or the `extends` / signature use in the source, or the configuration file line (opens the entry's text
    view at that line). Without an index there's an empty state with *Build index*.
    A *Chains / Meeting points* switch above the result chooses the view; meeting points as described in F12.9
    (heading with counts, Graph / List). In the chain lists a class shows a flag button while hovered.
    A *Flagged classes* menu button next to *Connection types* lists the flagged classes (a row unflags its class),
    *Flag a class…* and *Unflag all*. Flagging is not a step in back / forward.
    Every change to the inputs (incl. the type filter) or the selection is a step in back / forward.
  - **Diagnostics** (the findings of all jobs; "Diagnosen" in German): counts per type, filter by type/severity/path, detail panel with localized message, impact,
    expandable technical details and actions (open archive, copy path, show in file manager, retry decompile).
    A decompiler or class-file finding also opens its class. The overview's *Latest diagnostics* links here (*Show all*).
