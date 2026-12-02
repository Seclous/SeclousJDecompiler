import 'dart:async';

import 'package:seclous_jdecompiler/services/jobs/isolate_job.dart';
import 'package:seclous_jdecompiler/services/scan/archive_scanner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';

/// Runs an [ArchiveScanner] in a background isolate (arc42 §8.2, via [runIsolateJob]): the UI isolate
/// only receives progress events and the final result.
///
/// Cancellation is cooperative (the scanner checks a flag between steps, so open files are closed);
/// if the isolate doesn't stop within [killTimeout], it is killed.
///
/// `base` (not `final`) so tests can wrap it.
base class ScanIsolateRunner {
  static const killTimeout = Duration(seconds: 2);

  const ScanIsolateRunner();

  /// Returns the result, or `null` if [cancel] completed before the scan finished.
  Future<ScanResultIn?> run({
    required List<ScanInputIn> inputs,
    required String tempDirectory,
    required void Function(ScanProgressIn progress) onProgress,
    Future<void>? cancel,
    int maxDepth = ArchiveScanner.defaultMaxDepth,
    int memoryLimit = ArchiveScanner.defaultMemoryLimit,
  }) {
    return runIsolateJob<ScanResultIn>(
      debugName: 'scan',
      cancel: cancel,
      killTimeout: killTimeout,
      onMessage: (message) {
        if (message is ScanProgressIn) onProgress(message);
      },
      body: _body(inputs, tempDirectory, maxDepth, memoryLimit),
    );
  }

  /// Static so that the closure sent to the isolate only captures these (sendable) values.
  static Future<ScanResultIn> Function(IsolateJobContext context) _body(
    List<ScanInputIn> inputs,
    String tempDirectory,
    int maxDepth,
    int memoryLimit,
  ) =>
      (context) => ArchiveScanner(
        tempDirectory: tempDirectory,
        maxDepth: maxDepth,
        memoryLimit: memoryLimit,
        onProgress: context.send,
        isCancelled: () => context.isCancelled,
      ).scan(inputs);
}
