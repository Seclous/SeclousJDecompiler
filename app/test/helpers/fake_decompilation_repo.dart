import 'dart:async';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_repo.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';

/// In-memory [DecompilationRepo] for ViewModel and widget tests.
///
/// [decompileClass] returns [source] (or throws [failure]); a batch run reports [progressSteps], waits for
/// [release] (if set) or a cancel, then stores [nextSummary].
final class FakeDecompilationRepo implements DecompilationRepo {
  DecompilationSummaryEntity summary;
  DecompilationSummaryEntity nextSummary;
  DecompiledSourceEntity source;

  /// When set, every class/batch request throws this (e.g. `JavaTooOld`).
  AppException? failure;

  /// When set, batch runs wait for it (or a cancellation) before finishing.
  Completer<void>? release;

  /// When set, [decompileClass] waits for it.
  Completer<void>? classRelease;

  final calls = <String>[];

  FakeDecompilationRepo({
    this.summary = pendingSummary,
    this.nextSummary = doneSummary,
    DecompiledSourceEntity? source,
    this.failure,
  }) : source = source ?? vineflowerSource;

  static const progress = DecompileProgressEntity(
    archivesDone: 1,
    archivesTotal: 4,
    classesDone: 120,
    classesTotal: 480,
    failed: 1,
    currentPath: '/data/app.ear!/lib/core.jar!/com/acme/Invoice.class',
  );

  static const pendingSummary = DecompilationSummaryEntity(archiveCount: 4);

  static const doneSummary = DecompilationSummaryEntity(
    archiveCount: 4,
    decompiledArchiveCount: 4,
    classCount: 300,
    fallbackCount: 3,
    failedCount: 2,
  );

  static final vineflowerSource = DecompiledSourceEntity(
    entryName: 'com/acme/Invoice.class',
    engine: DecompilerEngine.vineflower,
    source: 'package com.acme;\n\npublic class Invoice {\n    private long id;\n}\n',
    decompiledAt: DateTime.utc(2026, 12, 2, 10),
  );

  static final cfrSource = DecompiledSourceEntity(
    entryName: 'com/acme/Invoice.class',
    engine: DecompilerEngine.cfr,
    source: '/*\n * Decompiled with CFR.\n */\npackage com.acme;\n\npublic class Invoice {}\n',
    error: 'Vineflower: IllegalStateException: boom',
    decompiledAt: DateTime.utc(2026, 12, 2, 10),
  );

  static final failedSource = DecompiledSourceEntity(
    entryName: 'com/acme/Invoice.class',
    engine: DecompilerEngine.none,
    error: 'Vineflower: boom\nCFR: bang',
    decompiledAt: DateTime.utc(2026, 12, 2, 10),
  );

  @override
  Future<DecompiledSourceEntity> decompileClass(
    String sha256,
    String entryName, {
    String? javaPath,
    bool force = false,
  }) async {
    calls.add('class:$sha256:$entryName:${javaPath ?? '-'}:${force ? 'force' : 'cached'}');
    await classRelease?.future;
    if (failure case final failure?) throw failure;
    return source;
  }

  @override
  Future<bool> decompileArchives({
    required void Function(DecompileProgressEntity progress) onProgress,
    String? sha256,
    String? javaPath,
    Future<void>? cancel,
  }) async {
    calls.add('batch:${sha256 ?? 'all'}');
    if (failure case final failure?) throw failure;
    onProgress(progress);
    final release = this.release;
    if (release != null) {
      final cancelled = await Future.any([
        release.future.then((_) => false),
        if (cancel != null) cancel.then((_) => true),
      ]);
      if (cancelled) return false;
    }
    summary = nextSummary;
    return true;
  }

  @override
  Future<DecompilationSummaryEntity> loadSummary() async {
    calls.add('summary');
    return summary;
  }
}
