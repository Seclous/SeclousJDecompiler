---
name: live-debug
description: Live debugging session for a bug the user sees in the running SeclousJDecompiler app (error/assertion in the console, log spam such as "Failed to update ui::AXTree", crash, wrong UI, jank) that Claude could not reproduce alone. Asks what's wrong, gives the matching terminal command to start the app with its output in a log file, watches the log while the user reproduces, adds temporary instrumentation if needed, finds the root cause, fixes it test-first and verifies it in the user's app. Use when the user reports a runtime bug, wants to "trigger it while you watch", or asks to debug the running app together.
---

# Live debugging with the user

The user drives the app (they have the setup that triggers the bug: workspace, window size, assistive
clients, timing), Claude watches the output and investigates. Proven on the AXTree bug (arc42 §11 TD-1).

Paths below: `APP` = `D:\Repos\SeclousJDecompiler\app`, `LOG` = `APP\build\flutter_run.log` (`build\` is
git-ignored), `SKILL` = this folder. Flutter version: `APP\.fvmrc`. `fvm` is **not** on PATH:
`%LOCALAPPDATA%\fvm-cli\fvm\fvm.exe`; Claude's own commands use the SDK directly:
`/c/Users/Seclous/fvm/versions/<version>/bin/flutter` and `…/bin/cache/dart-sdk/bin/dart.exe`.

## 1. Ask what's wrong

Use `AskUserQuestion` (one call, two questions):

1. **"What goes wrong?"** (header `Symptom`), options:
   - *Error or log spam in the console* – exception, assertion, `[ERROR:flutter/…]` lines (e.g. AXTree)
   - *Crash or freeze* – app closes, hangs, "Lost connection to device"
   - *Wrong or broken UI* – layout, overflow, wrong state, nothing happens on click
   - *Slow / janky* – stutter while scrolling, resizing, during jobs
2. **"Does it only happen in a release build?"** (header `Build`): *No / don't know (debug)* · *Only in release*

Also ask (plain text, same message) for the exact error text if they have it, and what they do before it
appears. Use whatever they already said in the conversation instead of asking again.

## 2. Give the start command

Pick the mode, then give the user this PowerShell block to run **in their own terminal** (not `!`: they need
the interactive `r`/`R`/`q` keys):

```powershell
cd D:\Repos\SeclousJDecompiler\app
& "$env:LOCALAPPDATA\fvm-cli\fvm\fvm.exe" flutter run -d windows <MODE> 2>&1 | Tee-Object -FilePath D:\Repos\SeclousJDecompiler\app\build\flutter_run.log
```

| Symptom | `<MODE>` | Why |
|---------|----------|-----|
| Error / log spam, wrong UI | *(empty, debug)* | Asserts, full stack traces, hot reload, VM service for tree dumps |
| Crash / freeze | `--verbose` | Engine/tool lines before the crash; "Lost connection" context |
| Slow / janky | `--profile` | Debug mode timings are meaningless; DevTools timeline via the VM service URL |
| Only in release | `--release` | No VM service, no asserts: rely on the log + `ErrorReporter` output |

Explain in one line that the output still shows in their terminal and is copied to the log for Claude.
If `flutter test` is running in the background, wait for it first: two Flutter commands contend for the
startup lock. Ask them to say when the window is up.

## 3. Watch

When they say it's running:

1. Check the log is fresh (PowerShell: `Get-Item LOG | Select Length,LastWriteTime`, `Get-Content LOG -Tail 5`).
   **No file → they launched without `Tee-Object`** (IDE run button, truncated paste): ask for a restart.
2. Arm a `Monitor` (timeout 1800000, re-arm on expiry). `Tee-Object` in Windows PowerShell 5.1 writes
   **UTF-16**: read the log with PowerShell `Get-Content`, not Grep/grep. Command:
   ```
   powershell.exe -NoProfile -Command "Get-Content 'D:\Repos\SeclousJDecompiler\app\build\flutter_run.log' -Wait | Where-Object { \$_ -match '<FILTER>' } | ForEach-Object { [Console]::Out.WriteLine(\$_); [Console]::Out.Flush() }"
   ```
   `<FILTER>` always includes `EXCEPTION|Exception|Lost connection|Application finished` plus the symptom's
   text (e.g. `AXTree`). Never pipe the raw log.
3. Give the go. Ask them to **stop at the first occurrence** and say what they did right before.
4. Every relaunch truncates the log: `TaskStop` the monitor on "Application finished", re-arm after the
   user says the new run is up.

## 4. Investigate

- **The first occurrence is the bug; repeats are often fallout** (e.g. the Windows accessibility bridge
  re-sends a failed update forever). Read the full block around the first one
  (`$l = Get-Content LOG; $i = ($l | Select-String '<text>' | Select -First 1).LineNumber; $l[($i-1)..($i+60)]`).
- Errors that name a node id, element or object without saying *what* it is → dump the live app through the
  VM service. The URL is in the log ("A Dart VM Service on Windows is available at:
  `http://127.0.0.1:PORT/TOKEN=/`") → `ws://127.0.0.1:PORT/TOKEN=/ws`:
  ```
  <dart.exe> run <SKILL>/scripts/vm_service_call.dart ws://127.0.0.1:PORT/TOKEN=/ws <extension>  > <scratchpad>/dump.txt
  ```
  Extensions: `ext.flutter.debugDumpSemanticsTreeInTraversalOrder`, `…InInverseHitTestOrder`,
  `ext.flutter.debugDumpApp` (widgets), `ext.flutter.debugDumpRenderTree`, `ext.flutter.debugDumpLayerTree`.
  Run it from the scratchpad, not from the app folder. Ask the user to pause while dumping.
- A dump only shows **now**. If the culprit is short-lived (ids gone from the dump), add a temporary recorder
  that logs history and have the user reproduce again (step 5).
- Read the framework source for the exact behaviour: Flutter SDK at
  `C:\Users\Seclous\fvm\versions\<version>\packages\flutter\lib\src`, Material at
  `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\material_ui-<ver>\lib\src` (Material is a package since 3.50).
- Check processes that change behaviour (UIA clients turn on semantics: `TabTip`, `TextInputHost`,
  Narrator, NVDA, password managers …): `Get-Process | Where ProcessName -match '…'`.

## 5. Temporary instrumentation (only if needed)

- Put it in its own file `APP/lib/debug_<topic>.dart` with a `// TEMPORARY` header, called from
  `main.dart` after `runApp` behind `if (kDebugMode)` with a `// TEMPORARY` comment; log to
  `APP/build/<topic>_trace.log`. Write **synchronously** (`RandomAccessFile.writeStringSync`); an
  un-awaited `IOSink.flush()` per frame throws "StreamSink is bound to a stream".
- Semantics (accessibility, AXTree): copy `SKILL/scripts/semantics_trace.dart` to
  `APP/lib/debug_semantics_trace.dart` and add
  `if (kDebugMode) installSemanticsTrace(r'D:\Repos\SeclousJDecompiler\app\build\semantics_trace.log');`.
  It logs every added / removed / moved semantics node per frame (id, parent, label/tooltip, rect, merge
  flags): look an engine-reported id up with `grep -n "#<id>\b"` (this file is UTF-8).
- `flutter analyze` on the two files must have no errors (infos are fine while temporary).
- Ask for a **full restart** (`q` + the same command): hot restart keeps engine-side state such as a broken
  accessibility tree.

## 6. Fix test-first

1. Explain the root cause to the user with the evidence (log lines, trace, framework source with
   file:line). Say so plainly when an earlier hypothesis turned out wrong.
2. **Reproduce in a test before changing code** (widget test or a reusable check in `test/helpers/`).
   Run it against the unfixed code and confirm it fails with the same error; a probe that passes means the
   reproduction is wrong, not that the bug is gone. Platform-specific bugs: `variant:
   TargetPlatformVariant.only(TargetPlatform.windows)`; mouse wheel: `TestPointer(1, PointerDeviceKind.mouse)`
   + `pointer.scroll(...)`.
3. Fix at the root (shared widget / helper) and add a guard that keeps it fixed (architecture rule,
   check in the screen tests). Mechanical multi-file edits: Edit tool, Git-Bash `sed` or a Dart script in the
   scratchpad (no Python here; mind CRLF files). Never PowerShell `Get-Content`/`Set-Content` round trips.
4. Unrelated bugs found on the way: fix only if small and clearly a bug, with its own test; say so.

## 7. Verify live, then clean up

1. Re-arm the monitor; the user restarts and reproduces the same steps (and harder).
2. **Silence is not proof**: confirm the trigger really happened in this run (e.g. the trace shows the popups
   that used to fail were opened, the code path's log lines appear). Report counts.
3. Remove all temporary instrumentation (`grep -rn "TEMPORARY\|debug_" app/lib` must be clean; `git diff
   app/lib/main.dart` empty) and any probe tests. Restore files whose only change is line endings
   (`git diff --stat` shows them without content changes).
4. Definition of done (`CLAUDE.md`): format, `flutter analyze` "No issues found!", all tests, coverage gate.
5. Record the root cause + fix in the `CLAUDE.md` decision log, update `docs/TODO.md`; anything under `docs/`
   (e.g. arc42 §11 risk/technical debt) only after the user explicitly approves the proposed change
   (`CLAUDE.md` rule 2), unless they explicitly asked for it. Don't commit unless asked.

## Don't

- Don't declare a bug "not reproducible" before trying it live with the user's setup.
- Don't fix based on a hypothesis that a failing test or the trace hasn't confirmed.
- Don't leave the monitor running after the session or instrumentation in `lib/`.
