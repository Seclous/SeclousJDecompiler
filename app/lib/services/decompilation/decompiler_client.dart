import 'dart:typed_data';

/// Decompiler engines hosted by the bridge.
enum DecompilerEngineIn { vineflower, cfr }

/// Queue order: a class the user opened (interactive) before batch jobs before background prefetching.
enum RequestPriorityIn { interactive, batch, background }

/// The library context (F4.4): archive files the decompilers may read referenced classes from.
/// [key] identifies the set, so the bridge re-indexes only when it changes.
final class LibrarySetIn {
  final String key;
  final List<String> paths;

  const LibrarySetIn({required this.key, required this.paths});

  static const empty = LibrarySetIn(key: '', paths: []);
}

/// Talks to the decompiler bridge (F4.6). Implemented by `BridgeProcessClient`; tests use fakes.
abstract interface class DecompilerClient {
  /// Decompiles [className] (internal name, `com/acme/Foo`) with [engine]. [classes] holds its bytes
  /// and those of its nested classes, keyed by internal name.
  ///
  /// Throws [BridgeRequestException] if the engine failed on this class (also when the JVM crashed
  /// while handling it), `TimeoutException` after [timeout] (the JVM is restarted),
  /// [BridgeCancelledException] if [cancel] completed first, [BridgeStartException] if the bridge can't
  /// be started and `JavaTooOld` if the JVM is too old for it.
  Future<String> decompile({
    required String javaExecutable,
    required DecompilerEngineIn engine,
    required String className,
    required Map<String, Uint8List> classes,
    required LibrarySetIn libraries,
    RequestPriorityIn priority = RequestPriorityIn.interactive,
    Duration timeout = const Duration(seconds: 30),
    Future<void>? cancel,
  });

  /// How many batch / background requests run at the same time (interactive requests get an extra
  /// slot, so they never wait for a batch to finish). Callers keep this many requests in flight.
  int get parallelism;

  /// Stops the bridge processes (a later request starts them again).
  Future<void> close();
}

/// The engine reported an error for the request, or the JVM died while handling it.
final class BridgeRequestException implements Exception {
  final String message;

  const BridgeRequestException(this.message);

  @override
  String toString() => 'BridgeRequestException: $message';
}

/// The bridge process could not be started or did not get ready.
final class BridgeStartException implements Exception {
  final String message;

  const BridgeStartException(this.message);

  @override
  String toString() => 'BridgeStartException: $message';
}

/// The request was cancelled before it finished.
final class BridgeCancelledException implements Exception {
  const BridgeCancelledException();

  @override
  String toString() => 'BridgeCancelledException';
}
