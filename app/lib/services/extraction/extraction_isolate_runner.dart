import 'dart:async';

import 'package:seclous_jdecompiler/services/extraction/archive_extractor.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_in.dart';
import 'package:seclous_jdecompiler/services/jobs/isolate_job.dart';

/// Runs an [ArchiveExtractor] in a background isolate (via [runIsolateJob]). Every finished archive is
/// handed to [run]'s `onArchive` right away, so the caller can store it while the next one is written.
///
/// `base` (not `final`) so tests can wrap it.
base class ExtractionIsolateRunner {
  static const killTimeout = Duration(seconds: 2);

  const ExtractionIsolateRunner();

  /// Returns the number of extracted archives, or `null` if [cancel] completed first.
  Future<int?> run({
    required List<ExtractTaskIn> tasks,
    required String root,
    required Set<String> keep,
    required void Function(ExtractedArchiveIn archive) onArchive,
    required void Function(ExtractProgressIn progress) onProgress,
    Future<void>? cancel,
  }) {
    return runIsolateJob<int>(
      debugName: 'extract',
      cancel: cancel,
      killTimeout: killTimeout,
      onMessage: (message) {
        switch (message) {
          case final ExtractedArchiveIn archive:
            onArchive(archive);
          case final ExtractProgressIn progress:
            onProgress(progress);
        }
      },
      body: _body(tasks, root, keep),
    );
  }

  /// Static so that the closure sent to the isolate only captures these (sendable) values.
  static Future<int> Function(IsolateJobContext context) _body(
    List<ExtractTaskIn> tasks,
    String root,
    Set<String> keep,
  ) =>
      (context) => ArchiveExtractor(
        root: root,
        onArchive: context.send,
        onProgress: context.send,
        isCancelled: () => context.isCancelled,
      ).run(tasks, keep: keep);
}
