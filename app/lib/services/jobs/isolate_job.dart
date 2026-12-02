import 'dart:async';
import 'dart:isolate';

/// Handle a job body uses inside its background isolate.
final class IsolateJobContext {
  final SendPort _reply;
  bool _cancelled = false;

  IsolateJobContext._(this._reply);

  /// `true` once cancellation was requested; the body should stop at its next checkpoint.
  bool get isCancelled => _cancelled;

  /// Sends [message] (progress, partial results) to the `onMessage` callback in the calling isolate.
  void send(Object? message) => _reply.send(_Message(message));
}

/// Runs [body] in a background isolate (arc42 §8.2) and returns its result, or `null` if [cancel]
/// completed before the body finished.
///
/// Cancellation is cooperative: [IsolateJobContext.isCancelled] turns `true` and the body is expected
/// to stop (any exception it throws while cancelled counts as cancellation, so open files are closed by
/// its `finally` blocks). If the isolate hasn't stopped within [killTimeout], it is killed.
///
/// [body] is sent to the isolate, so it must only capture sendable values: build it in a static
/// function that takes just the job's inputs (a closure inside the caller would capture its callbacks).
///
/// Errors of the body are rethrown in the calling isolate; the original error object is kept when it
/// can be sent (e.g. `FileSystemException`, so a full disk still maps to `StorageFull`).
Future<R?> runIsolateJob<R>({
  required String debugName,
  required Future<R> Function(IsolateJobContext context) body,
  void Function(Object? message)? onMessage,
  Future<void>? cancel,
  Duration killTimeout = const Duration(seconds: 2),
}) async {
  final port = ReceivePort();
  final done = Completer<R?>();
  SendPort? control;
  var cancelled = false;
  Timer? killTimer;
  Isolate? isolate;

  void finish(R? result, [Object? error, StackTrace? stackTrace]) {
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
      case _Message(:final payload):
        if (!cancelled) onMessage?.call(payload);
      case _Done(:final result):
        finish(result as R);
      case _Cancelled():
        finish(null);
      case _Failed(:final error, :final stackTrace):
        finish(null, error, StackTrace.fromString(stackTrace));
      case [final Object error, final Object? stackTrace]:
        // Uncaught error (onError port).
        finish(null, StateError('$debugName failed: $error'), StackTrace.fromString('$stackTrace'));
      case null:
        // Isolate exited (onExit port) without a result.
        finish(null, cancelled ? null : StateError('$debugName isolate exited unexpectedly'));
    }
  });

  unawaited(cancel?.then((_) => requestCancel()));

  try {
    isolate = await Isolate.spawn(
      _main<R>,
      _Request<R>(port.sendPort, body),
      onError: port.sendPort,
      onExit: port.sendPort,
      debugName: debugName,
    );
  } catch (e, st) {
    finish(null, e, st);
  }
  return done.future;
}

const _cancelMessage = 'cancel';

Future<void> _main<R>(_Request<R> request) async {
  final control = ReceivePort();
  final context = IsolateJobContext._(request.reply);
  control.listen((message) {
    if (message == _cancelMessage) context._cancelled = true;
  });
  request.reply.send(control.sendPort);

  Object reply;
  try {
    reply = _Done(await request.body(context));
  } catch (e, st) {
    reply = context.isCancelled ? const _Cancelled() : _Failed(e, '$st');
  }
  control.close();
  try {
    Isolate.exit(request.reply, reply);
  } on ArgumentError {
    // The error object holds something that can't be sent; send its text instead.
    final failed = reply is _Failed ? reply : null;
    Isolate.exit(request.reply, _Failed(StateError('${failed?.error ?? reply}'), failed?.stackTrace ?? ''));
  }
}

final class _Request<R> {
  final SendPort reply;
  final Future<R> Function(IsolateJobContext context) body;

  const _Request(this.reply, this.body);
}

final class _Message {
  final Object? payload;

  const _Message(this.payload);
}

final class _Done {
  final Object? result;

  const _Done(this.result);
}

final class _Cancelled {
  const _Cancelled();
}

final class _Failed {
  final Object error;
  final String stackTrace;

  const _Failed(this.error, this.stackTrace);
}
