# 10. Quality Requirements

> Status: **Approved** (2026-12-02; QS15 updated 2026-12-03)
> Reference machine: 8 cores, 16 GB RAM, NVMe SSD, Windows 11 / Ubuntu 24.04.

## 10.1 Quality tree

```
Quality
├── Fidelity ........... QS1, QS2, QS3
├── Confidentiality .... QS4
├── Low setup .......... QS5, QS6
├── Performance ........ QS7, QS8, QS9, QS10
├── Robustness ......... QS11, QS12
├── Usability .......... QS13, QS14
└── Maintainability .... QS15, QS16, QS17
```

## 10.2 Quality scenarios

| ID | Scenario | Target |
|----|----------|--------|
| QS1 | Every extracted entry is compared to its source (SHA-256 / CRC32) | 100 % byte-identical, verified by integration tests on all fixtures |
| QS2 | An archive containing `a.class` and `A.class`, `CON.class` and a 300-char path is extracted on Windows and Linux | All entries stored, original names shown in UI and export |
| QS3 | A workspace is copied from Windows to Linux and reopened | Opens without rescan; all names resolve |
| QS4 | The app runs a full scan + decompile batch | Zero outbound network connections (dependency check + manual firewall test before release) |
| QS5 | Fresh machine without Java: user opens a jar | Tree, metadata, xrefs, search and export work; decompile shows a "Java ≥ 17 required" prompt with a path picker |
| QS6 | User with Java 21 on `PATH` starts decompiling | Works without any configuration |
| QS7 | Scan + extract + index 5k archives / 1M classes | ≤ 15 min, peak app memory ≤ 2 GB |
| QS8 | User opens a class not decompiled yet (warm JVM) | Source shown in ≤ 2 s (p95) |
| QS9 | Name search over 1M classes | First results ≤ 200 ms |
| QS10 | UI during any background job | No visible jank; frames ≤ 16 ms (p95); every job can be cancelled within 2 s |
| QS11 | Scan includes corrupt, truncated, encrypted or zip-slip archives | The scan completes; each problem is reported as a finding |
| QS12 | Vineflower crashes or hangs on a class | CFR fallback after a timeout (30 s); the batch continues |
| QS13 | User switches the language to German or the theme to dark | Applies immediately; no untranslated strings; every screen readable in both themes |
| QS14 | User sees an error | Localized, actionable message, never a raw stack trace (details expandable) |
| QS15 | Developer/Claude adds a new feature | Follows the documented layering, using an existing feature as template (domain/data/state/presentation/tests/l10n) |
| QS16 | Code change | `dart format`, `flutter analyze` (zero warnings) and tests pass; coverage ≥ 80 % on `lib/core` + `lib/services` |
| QS17 | Developer setup | `fvm install && fvm flutter run -d windows|linux` works after cloning (plus a JDK to build the bridge jar) |
