# 2. Architecture Constraints

> Status: **Approved** (2026-12-02)

## 2.1 Technical constraints

| ID | Constraint | Background |
|----|------------|------------|
| TC1 | Flutter desktop app in Dart; Flutter SDK pinned with **fvm** (`.fvmrc`) to the latest stable release at scaffolding time | Single codebase for both OSes; reproducible builds |
| TC2 | Target platforms: **Windows 11 x64** and **Ubuntu 24.04+ x64** (GTK3). No macOS, no mobile, no web | Requirement |
| TC3 | **No network access at all**: no update checks, telemetry, Maven/Nexus lookups or runtime downloads | Confidentiality |
| TC4 | Decompilation needs a **user-provided Java ≥ 17**. The app detects Java (configured path → `JAVA_HOME` → `PATH`) and, if none is found or it is < 17, asks the user for a Java home directory. No JRE is bundled | Small distribution; Vineflower requires Java 17 |
| TC5 | Vineflower (Apache-2.0) and CFR (MIT) jars are **bundled** with the app; their license notices ship with it | Follows from TC3 |
| TC6 | Bytecode view uses `javap` from the configured Java; if it's missing (JRE), the feature is hidden | Decision; no extra bundled tooling |
| TC7 | Extraction, inspection, xref and search are **pure Dart**, with no Java dependency | "Works out of the box" |
| TC8 | Persistence = user-chosen **workspace directory** plus an embedded **SQLite** database inside it | Reopen without rescan; no server |
| TC9 | Distribution: **portable** Windows `.zip` and Linux `.tar.gz`; no installer, no admin rights | Decision |
| TC10 | Original class/archive bytes are never modified; any transformation (e.g. mapping) works on in-memory copies | Fidelity |

## 2.2 Organizational constraints

| ID | Constraint |
|----|------------|
| OC1 | Proprietary, internal Seclous tool |
| OC2 | Documentation, code comments and commit messages in **English**; arc42 in Markdown under `docs/` |
| OC3 | `CLAUDE.md` is maintained autonomously by Claude; **all other docs change only after explicit approval** by the product owner |
| OC4 | GitHub hosting; the CI/branching/release workflow is to be defined later |
| OC5 | Agentic development: recurring tasks are captured as project skills in `.claude/skills/` |

## 2.3 Conventions

| ID | Convention |
|----|------------|
| CV1 | Architecture and code style follow the reference repo `Avdiji/flutter_supabase_login` (see 5. Building Block View) |
| CV2 | State management/DI: **Riverpod 3.x without code generation**; ViewModels are `Notifier`/`AsyncNotifier` |
| CV3 | `final class` by default, `final` locals (no `final` on parameters: Dart 3.14 `extraneous_modifier`), `const` wherever possible; `flutter_lints` + the reference repo's extra rules |
| CV4 | All user-facing strings come from ARB files (gen-l10n), EN is the template, DE is complete; no hard-coded UI strings |
| CV5 | All colors/styles come from the theme (`config/theme.dart`, `config/constants.dart`); every screen works in light and dark mode |
| CV6 | Exceptions are mapped centrally (see 8. Crosscutting Concepts); no raw exception text in the UI |
| CV7 | Tests: unit + widget + golden (light/dark) + integration; coverage ≥ 80 % on `lib/core` and `lib/services` |
