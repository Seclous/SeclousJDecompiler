# 1. Introduction and Goals

> Status: **Approved** (2026-12-02)

## 1.1 Purpose

SeclousJDecompiler is a desktop application for Windows and Linux that finds every Java archive
in one or more user-selected files/directories (recursively, including archives nested inside
archives), extracts them losslessly, makes their contents inspectable and decompiles class files
to readable Java source. It loses as little original information as possible.

Typical users: security reviewers, developers debugging third-party libraries, and people auditing
the inventory of an application server or a fat jar.

## 1.2 Feature overview (MVP)

| # | Feature | Needs Java |
|---|---------|------------|
| F1 | **Scan**: walk files/dirs, detect archives by magic bytes `PK\x03\x04` (any extension, incl. `.jar/.war/.ear/.zip/.jmod/.aar`), recurse into nested archives up to a depth limit, deduplicate by SHA-256 | No |
| F2 | **Extract**: lossless, byte-identical extraction into a workspace mirroring the nesting (`app.ear!/web.war!/WEB-INF/lib/core.jar!/…`), CRC32 verified, one folder per archive | No |
| F3 | **Inspect**: archive metadata (manifest, `pom.properties` GAV, multi-release versions, hashes, sizes), class metadata (major version → Java version, access flags, super/interfaces) | No |
| F4 | **Decompile**: Vineflower (primary) with CFR fallback, all scanned jars as library context; lazy on open (cached) plus batch jobs with progress and cancellation | Yes (≥ 17) |
| F5 | **Code viewer**: read-only, syntax-highlighted Java source; bytecode view via `javap -c -p` if the configured Java is a JDK, hidden otherwise | Yes |
| F6 | **Cross-reference index**: built from class-file constant pools (Class/Methodref/Fieldref) and method bytecode (use counts per member); navigable class references, "used by", archive-to-archive dependencies | No |
| F7 | **Search**: file, class and member names (Go to File / Search Everywhere); filterable by file mask and archive; a full-text index (text entries, decompiled sources, constant-pool strings) is kept but has no UI since Find in Files was removed | No |
| F8 | **Inventory export**: archives with path, nesting, SHA-256, class versions, manifest and GAV, exported as JSON/CSV | No |
| F9 | **ProGuard/R8 mappings**: apply a `mapping.txt` to show deobfuscated names in tree, xrefs and decompiled output | Partly |
| F10 | **Workspace persistence**: reopen a workspace without rescanning | No |
| F11 | Dark/light/system theme; English + German UI | No |
| F12 | **Connection finder**: every chain of class references between two classes up to N hops, in both directions, explicit (bytecode) and implicit (generics, reflection strings, configuration files, possible dispatch), filterable by connection type | No |

**Backlog (not MVP):** archive diff.

## 1.3 Quality goals

Top goals, in priority order. Each one is refined into measurable scenarios in
[10-quality-requirements.md](10-quality-requirements.md).

| Prio | Quality goal | Motivation |
|------|--------------|------------|
| 1 | **Fidelity**: extraction is lossless and never modifies original bytes | The core promise of the tool; results must be usable as evidence and as input for other bytecode tools |
| 2 | **Confidentiality / offline**: the app never opens a network connection | The analysed code is often confidential; hash lookups alone would leak what is being analysed |
| 3 | **Low setup**: extraction/inspection work out of the box; decompilation only needs Java ≥ 17 | Nobody should have to install anything to get started |
| 4 | **Scalability and responsiveness**: ~5k archives / ~1M classes while the UI stays fluid | Real-world app servers and fat-jar collections are this large |
| 5 | **Robustness**: one malformed archive or class never aborts a scan or decompile batch | Real-world archives are often broken, odd or obfuscated |
| 6 | **Maintainability / testability**: consistent layered architecture, ≥ 80 % coverage on core/services | Long-lived internal tool, developed largely with agentic assistance |

## 1.4 Stakeholders

| Role | Expectation |
|------|-------------|
| Product owner / lead dev (Seclous) | Approves docs and architecture decisions; small, maintainable codebase |
| End users (reviewers, devs) | Fast, trustworthy results; no setup; works offline |
| Claude Code (agentic contributor) | Clear conventions in `CLAUDE.md`, project skills, testable seams |
