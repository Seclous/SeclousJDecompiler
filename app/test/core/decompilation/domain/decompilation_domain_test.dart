import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';

void main() {
  DecompileProgressEntity progress(int archivesDone, int archivesTotal, int classesDone, int classesTotal) =>
      DecompileProgressEntity(
        archivesDone: archivesDone,
        archivesTotal: archivesTotal,
        classesDone: classesDone,
        classesTotal: classesTotal,
        failed: 0,
      );

  test('progress fraction by classes, else by archives, done when there is nothing to do', () {
    expect(progress(0, 4, 50, 200).fraction, 0.25);
    expect(progress(0, 4, 300, 200).fraction, 1);
    expect(progress(1, 4, 0, 0).fraction, 0.25);
    expect(progress(0, 0, 0, 0).fraction, 1);
  });

  test('summary: pending archives', () {
    expect(const DecompilationSummaryEntity(archiveCount: 3, decompiledArchiveCount: 1).pendingArchiveCount, 2);
    expect(const DecompilationSummaryEntity(archiveCount: 3, decompiledArchiveCount: 3).hasPending, isFalse);
    expect(const DecompilationSummaryEntity().hasPending, isFalse);
  });

  test('a source without text failed', () {
    final at = DateTime.utc(2026);
    expect(
      DecompiledSourceEntity(entryName: 'A.class', engine: DecompilerEngine.none, decompiledAt: at).failed,
      isTrue,
    );
    expect(
      DecompiledSourceEntity(entryName: 'A.class', engine: DecompilerEngine.cfr, source: '', decompiledAt: at).failed,
      isFalse,
    );
  });
}
