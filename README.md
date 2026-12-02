# SeclousJDecompiler

A desktop app (Windows 11 x64, Ubuntu 24.04+ x64) that recursively finds, extracts, inspects and
decompiles Java archives (JAR, WAR, EAR, ZIP, JMOD, …), including archives nested inside
archives, losing as little original information as possible. It works fully **offline**.

> Status: early development. See the [feature list](docs/feature-list.md) for what is planned.

## Extracting vs. decompiling

|          | Extract (`.jar → .class`) | Decompile (`.class → .java`) |
|----------|---------------------------|------------------------------|
| Result   | Original bytecode, 1:1    | Readable, reconstructed source |
| Fidelity | Lossless                  | No comments/Javadoc; local names only if stored |
| Needs Java | No                      | Yes, Java ≥ 17 |

## Requirements

- **Using the app:** nothing for extraction and inspection. For decompilation you need a Java runtime
  ≥ 17 (the app finds it via `JAVA_HOME`/`PATH` or asks for the path). A full JDK also enables the
  bytecode (`javap`) view.
- **Developing:**
  - [fvm](https://fvm.app) (Flutter version is pinned in `app/.fvmrc`)
  - Windows: Visual Studio 2022 with the "Desktop development with C++" workload (for `flutter build windows`)
  - Linux: `clang cmake ninja-build pkg-config libgtk-3-dev`
  - A JDK ≥ 17 to build the decompiler bridge jar (once it exists)

## Getting started

```sh
cd app
fvm install                 # installs the pinned Flutter SDK
fvm flutter pub get
fvm flutter gen-l10n
fvm flutter run -d windows  # or: -d linux
```

Quality checks:

```sh
fvm dart format .
fvm flutter analyze
fvm flutter test
```

## Repository layout

```
app/          Flutter desktop application (package seclous_jdecompiler)
docs/         arc42 architecture docs, feature list, UI guidelines
.claude/      Claude Code project skills
CLAUDE.md     Working agreement + decision log (maintained by Claude)
```

## Documentation

- [Architecture (arc42)](docs/arc42/README.md)
- [Feature list](docs/feature-list.md)
- [UI guidelines](docs/ui-guidelines.md)

## Legal

Proprietary, for internal Seclous use. Decompiling third-party software may be restricted by its
license; in the EU only narrow exceptions apply (Software Directive 2009/24/EC, Art. 6). Users are
responsible for making sure they're permitted to decompile the code they analyse.

Bundled third-party components: Vineflower (Apache-2.0), CFR (MIT). Their notices are shipped with
the application.
