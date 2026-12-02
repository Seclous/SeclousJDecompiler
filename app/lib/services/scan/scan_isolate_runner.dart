import 'dart:async';
import 'dart:isolate';

import 'package:seclous_jdecompiler/services/scan/archive_scanner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';

/// Runs an [ArchiveScanner] in a background isolate (arc42 §8.2): the UI isolate only receives
/// progress events and the final result.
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
  }) async {
    final port = ReceivePort();
    final done = Completer<ScanResultIn?>();
    SendPort? control;
    var cancelled = false;
    Timer? killTimer;
    Isolate? isolate;

    void finish(ScanResultIn? result, [Object? error, StackTrace? stackTrace]) {
      if (done.isCompleted) return;
      killTimer?.cancel();
      port.close();
      if (error != null) {
        done.completeError(error, stackTrace);
      } else {
        done.complete(cancelled ? null : result);
      }
    }

    void requestCancel() {
      if (done.isCompleted || cancelled) return;
      cancelled = true;
      control?.send(_cancelMessage);
      killTimer = Timer(killTimeout, () {
        isolate?.kill(priority: Isolate.immediate);
        finish(null);
      });
    }

    port.listen((message) {
      switch (message) {
        case final SendPort sendPort:
          control = sendPort;
          if (cancelled) sendPort.send(_cancelMessage);
        case final ScanProgressIn progress:
          if (!cancelled) onProgress(progress);
        case _Done(:final result):
          finish(result);
        case _Cancelled():
          finish(null);
        case _Failed(:final error, :final stackTrace):
          finish(null, StateError('Scan failed: $error'), StackTrace.fromString(stackTrace));
        case [final Object error, final Object? stackTrace]:
          // Uncaught error (onError port).
          finish(null, StateError('Scan failed: $error'), StackTrace.fromString('$stackTrace'));
        case null:
          // Isolate exited (onExit port) without a result.
          finish(null, cancelled ? null : StateError('Scan isolate exited unexpectedly'));
      }
    });

    unawaited(cancel?.then((_) => requestCancel()));

    try {
      isolate = await Isolate.spawn(
        _main,
        _Request(port.sendPort, inputs, tempDirectory, maxDepth, memoryLimit),
        onError: port.sendPort,
        onExit: port.sendPort,
        debugName: 'scan',
      );
    } catch (e, st) {
      finish(null, e, st);
    }
    return done.future;
  }

  static const _cancelMessage = 'cancel';

  static Future<void> _main(_Request request) async {
    final control = ReceivePort();
    var cancelled = false;
    control.listen((message) {
      if (message == _cancelMessage) cancelled = true;
    });
    request.reply.send(control.sendPort);

    final scanner = ArchiveScanner(
      tempDirectory: request.tempDirectory,
      maxDepth: request.maxDepth,
      memoryLimit: request.memoryLimit,
      onProgress: request.reply.send,
      isCancelled: () => cancelled,
    );
    try {
      final result = await scanner.scan(request.inputs);
      control.close();
      Isolate.exit(request.reply, _Done(result));
    } on ScanCancelledException {
      control.close();
      Isolate.exit(request.reply, const _Cancelled());
    } catch (e, st) {
      control.close();
      Isolate.exit(request.reply, _Failed('$e', '$st'));
    }
  }
}

final class _Request {
  final SendPort reply;
  final List<ScanInputIn> inputs;
  final String tempDirectory;
  final int maxDepth;
  final int memoryLimit;

  const _Request(this.reply, this.inputs, this.tempDirectory, this.maxDepth, this.memoryLimit);
}

final class _Done {
  final ScanResultIn result;

  const _Done(this.result);
}

final class _Cancelled {
  const _Cancelled();
}

final class _Failed {
  final String error;
  final String stackTrace;

  const _Failed(this.error, this.stackTrace);
}
