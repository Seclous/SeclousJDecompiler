import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';

/// Runs the bridge jar in a small pool of long-lived JVMs (F4.6), one request per JVM at a time, over
/// JSON-lines (protocol: `bridge/src/.../Bridge.java`).
///
/// - Up to [batchWorkers] JVMs serve batch and background requests in parallel; one more slot is kept for
///   interactive requests, so a class the user opens never waits behind a batch.
/// - The queue is ordered interactive → batch → background (FIFO within a priority).
/// - A request that times out or is cancelled kills only its JVM (a hanging decompiler thread can't be
///   stopped safely); the slot starts a new one for its next request and re-sends the library context.
///   A JVM is also restarted when the Java executable changes.
/// - JVMs other than the first are shut down after [idleTimeout] without work.
/// - Each JVM may use at most 50 % / pool size of the RAM for its heap.
final class BridgeProcessClient implements DecompilerClient {
  final String jarPath;
  final Duration startTimeout;

  /// Indexing thousands of archives takes a while.
  final Duration libraryTimeout;

  /// Parallel batch / background requests (plus one slot for interactive ones).
  final int batchWorkers;
  final Duration idleTimeout;

  BridgeProcessClient({
    required this.jarPath,
    this.startTimeout = const Duration(seconds: 30),
    this.libraryTimeout = const Duration(minutes: 5),
    int? batchWorkers,
    this.idleTimeout = const Duration(seconds: 60),
  }) : batchWorkers = batchWorkers ?? defaultBatchWorkers;

  /// Half the logical processors (Vineflower is CPU-bound and single-threaded per request), 1–4.
  static int get defaultBatchWorkers => (Platform.numberOfProcessors ~/ 2).clamp(1, 4);

  @override
  int get parallelism => batchWorkers;

  late final List<_Slot> _slots = List.generate(batchWorkers + 1, _Slot.new);
  final _queue = <_Job>[];
  bool _closed = false;

  @override
  Future<String> decompile({
    required String javaExecutable,
    required DecompilerEngineIn engine,
    required String className,
    required Map<String, Uint8List> classes,
    required LibrarySetIn libraries,
    RequestPriorityIn priority = RequestPriorityIn.interactive,
    Duration timeout = const Duration(seconds: 30),
    Future<void>? cancel,
  }) {
    _closed = false;
    final job = _Job(
      javaExecutable: javaExecutable,
      libraries: libraries,
      timeout: timeout,
      priority: priority,
      request: {
        'op': 'decompile',
        'engine': engine.name,
        'name': className,
        'classes': {for (final e in classes.entries) e.key: base64Encode(e.value)},
      },
    );
    cancel?.then((_) => job.cancel(this));
    // After the queued jobs of the same or a higher priority.
    final index = _queue.indexWhere((j) => j.priority.index > priority.index);
    _queue.insert(index < 0 ? _queue.length : index, job);
    _pump();
    return job.completer.future.then((response) => response['source'] as String);
  }

  void _pump() {
    while (_queue.isNotEmpty) {
      final job = _queue.first;
      final idle = [
        for (final s in _slots)
          if (s.job == null) s,
      ];
      if (idle.isEmpty) return;
      if (job.priority != RequestPriorityIn.interactive) {
        final busy = _slots.where((s) => s.job != null && s.job!.priority != RequestPriorityIn.interactive).length;
        // Interactive jobs are always queued first, so nothing behind this one could run either.
        if (busy >= batchWorkers) return;
      }
      // Prefer a running JVM with the same Java and library context (no restart, no re-indexing).
      final slot =
          idle.where((s) => s.isWarmFor(job)).firstOrNull ??
          idle.where((s) => s.session?.alive ?? false).firstOrNull ??
          idle.first;
      _queue.removeAt(0);
      unawaited(_execute(slot, job));
    }
  }

  Future<void> _execute(_Slot slot, _Job job) async {
    slot
      ..job = job
      ..idleTimer?.cancel();
    try {
      if (job.completer.isCompleted) return;
      final session = await _ensureSession(slot, job.javaExecutable);
      if (session.libraryKey != job.libraries.key) {
        await session.send({'op': 'libraries', 'paths': job.libraries.paths}, libraryTimeout);
        session.libraryKey = job.libraries.key;
      }
      if (job.completer.isCompleted) return;
      final response = await session.send(job.request, job.timeout);
      if (!job.completer.isCompleted) job.completer.complete(response);
    } on TimeoutException catch (e, st) {
      slot.kill();
      if (!job.completer.isCompleted) job.completer.completeError(e, st);
    } catch (e, st) {
      if (!job.completer.isCompleted) job.completer.completeError(e, st);
    } finally {
      slot.job = null;
      if (slot.index > 0 && !_closed) {
        slot.idleTimer = Timer(idleTimeout, () {
          if (slot.job == null) unawaited(slot.shutdown());
        });
      }
      _pump();
    }
  }

  Future<_Session> _ensureSession(_Slot slot, String javaExecutable) async {
    final current = slot.session;
    if (current != null && current.alive && current.javaExecutable == javaExecutable) return current;
    slot.kill();
    final session = await _Session.start(javaExecutable, jarPath, startTimeout, maxRamPercentage: 50 / _slots.length);
    if (_closed) {
      session.kill();
      throw const BridgeCancelledException();
    }
    slot.session = session;
    return session;
  }

  @override
  Future<void> close() async {
    _closed = true;
    final queued = [..._queue];
    _queue.clear();
    for (final job in queued) {
      if (!job.completer.isCompleted) job.completer.completeError(const BridgeCancelledException());
    }
    await Future.wait([for (final slot in _slots) slot.shutdown()]);
  }
}

/// One JVM of the pool and the job it runs.
final class _Slot {
  final int index;
  _Session? session;
  _Job? job;
  Timer? idleTimer;

  _Slot(this.index);

  bool isWarmFor(_Job job) {
    final s = session;
    return s != null && s.alive && s.javaExecutable == job.javaExecutable && s.libraryKey == job.libraries.key;
  }

  void kill() {
    final s = session;
    session = null;
    s?.kill();
  }

  Future<void> shutdown() async {
    idleTimer?.cancel();
    final s = session;
    session = null;
    await s?.shutdown();
  }
}

final class _Job {
  final String javaExecutable;
  final LibrarySetIn libraries;
  final Duration timeout;
  final RequestPriorityIn priority;
  final Map<String, Object?> request;
  final completer = Completer<Map<String, Object?>>();

  _Job({
    required this.javaExecutable,
    required this.libraries,
    required this.timeout,
    required this.priority,
    required this.request,
  });

  void cancel(BridgeProcessClient client) {
    if (completer.isCompleted) return;
    client._queue.remove(this);
    completer.completeError(const BridgeCancelledException());
    // Running: its JVM is busy with this request; stop it so the slot is free again right away.
    for (final slot in client._slots) {
      if (identical(slot.job, this)) slot.kill();
    }
  }
}

final class _Session {
  final String javaExecutable;
  final Process _process;
  final _pending = <int, Completer<Map<String, Object?>>>{};
  final _stderr = ListQueue<String>();
  var _nextId = 1;
  bool alive = true;
  String? libraryKey;

  _Session(this.javaExecutable, this._process);

  static Future<_Session> start(
    String javaExecutable,
    String jarPath,
    Duration timeout, {
    required double maxRamPercentage,
  }) async {
    if (!await File(jarPath).exists()) throw BridgeStartException('Bridge jar not found: $jarPath');
    final Process process;
    try {
      process = await Process.start(javaExecutable, [
        '-Xss8m',
        '-XX:+UseSerialGC',
        '-XX:MaxRAMPercentage=${maxRamPercentage.toStringAsFixed(1)}',
        '-Dfile.encoding=UTF-8',
        '-Djava.awt.headless=true',
        '-jar',
        jarPath,
      ]);
    } on ProcessException catch (e) {
      throw BridgeStartException('Cannot start $javaExecutable: ${e.message}');
    }
    process.stdin.encoding = utf8;
    final session = _Session(javaExecutable, process);
    final ready = Completer<void>();

    process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      final Object? message;
      try {
        message = jsonDecode(line);
      } on FormatException {
        return;
      }
      if (message is! Map<String, Object?>) return;
      switch (message) {
        case {'event': 'ready'}:
          if (!ready.isCompleted) ready.complete();
        case {'event': 'error', 'error': 'javaTooOld', 'javaVersion': final int found}:
          if (!ready.isCompleted) {
            final required = message['requiredVersion'];
            ready.completeError(JavaTooOld(foundVersion: found, requiredVersion: required is int ? required : 17));
          }
        case {'id': final int id}:
          session._pending.remove(id)?.complete(message);
      }
    }, onError: (Object _) {});
    process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      session._stderr.add(line);
      if (session._stderr.length > 20) session._stderr.removeFirst();
    }, onError: (Object _) {});

    unawaited(
      process.exitCode.then((code) {
        session.alive = false;
        final detail = session._stderr.join('\n');
        if (!ready.isCompleted) {
          ready.completeError(
            BridgeStartException('Bridge exited with code $code${detail.isEmpty ? '' : ': $detail'}'),
          );
        }
        final pending = [...session._pending.values];
        session._pending.clear();
        for (final completer in pending) {
          completer.completeError(
            BridgeRequestException('Bridge exited with code $code${detail.isEmpty ? '' : ': $detail'}'),
          );
        }
      }),
    );

    try {
      await ready.future.timeout(timeout);
    } on TimeoutException {
      session.kill();
      throw BridgeStartException('Bridge did not start within ${timeout.inSeconds} s');
    } catch (_) {
      session.kill();
      rethrow;
    }
    return session;
  }

  /// Sends [request] and waits for its response; a response with `ok: false` throws [BridgeRequestException].
  Future<Map<String, Object?>> send(Map<String, Object?> request, Duration timeout) async {
    if (!alive) throw const BridgeRequestException('Bridge is not running');
    final id = _nextId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    try {
      _process.stdin.writeln(jsonEncode({'id': id, ...request}));
    } catch (e) {
      _pending.remove(id);
      throw BridgeRequestException('Cannot write to the bridge: $e');
    }
    final Map<String, Object?> response;
    try {
      response = await completer.future.timeout(timeout);
    } finally {
      _pending.remove(id);
    }
    if (response['ok'] != true) throw BridgeRequestException('${response['error'] ?? 'Unknown error'}');
    return response;
  }

  void kill() {
    if (!alive) return;
    alive = false;
    _process.kill();
  }

  Future<void> shutdown() async {
    if (!alive) return;
    try {
      await send({'op': 'shutdown'}, const Duration(seconds: 2));
      await _process.exitCode.timeout(const Duration(seconds: 2));
    } catch (_) {
      // Fall through to kill.
    }
    kill();
  }
}
