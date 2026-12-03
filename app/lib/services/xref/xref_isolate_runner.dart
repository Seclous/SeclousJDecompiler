import 'dart:async';

import 'package:seclous_jdecompiler/services/jobs/isolate_job.dart';
import 'package:seclous_jdecompiler/services/xref/archive_indexer.dart';
import 'package:seclous_jdecompiler/services/xref/xref_in.dart';

/// Runs an [ArchiveIndexer] in a background isolate (via [runIsolateJob]). Every finished archive is
/// handed to [run]'s `onArchive` right away, so the caller can store it while the next one is read.
///
/// `base` (not `final`) so tests can wrap it.
base class XrefIsolateRunner {
  static const killTimeout = Duration(seconds: 2);

  const XrefIsolateRunner();

  /// Returns the number of processed archives, or `null` if [cancel] completed first.
  Future<int?> run({
    required List<IndexNodeIn> roots,
    required String tempDirectory,
    required void Function(IndexedArchiveIn archive) onArchive,
    required void Function(IndexProgressIn progress) onProgress,
    Future<void>? cancel,
  }) {
    return runIsolateJob<int>(
      debugName: 'xref',
      cancel: cancel,
      killTimeout: killTimeout,
      onMessage: (message) {
        switch (message) {
          case final IndexedArchiveIn archive:
            onArchive(archive);
          case final IndexProgressIn progress:
            onProgress(progress);
        }
      },
      body: _body(roots, tempDirectory),
    );
  }

  /// Static so that the closure sent to the isolate only captures these (sendable) values.
  static Future<int> Function(IsolateJobContext context) _body(List<IndexNodeIn> roots, String tempDirectory) =>
      (context) => ArchiveIndexer(
        tempDirectory: tempDirectory,
        onArchive: context.send,
        onProgress: context.send,
        isCancelled: () => context.isCancelled,
      ).run(roots);
}
