import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';

/// A recorded bridge request.
typedef Request = ({DecompilerEngineIn engine, String className, Set<String> classes, RequestPriorityIn priority});

/// Scriptable [DecompilerClient]: [respond] decides per request (return source or throw).
final class FakeDecompilerClient implements DecompilerClient {
  final requests = <Request>[];
  final librarySets = <LibrarySetIn>[];
  Future<String> Function(Request request, Future<void>? cancel) respond;
  var closed = false;

  /// Batch requests the service keeps in flight.
  @override
  int parallelism = 1;

  FakeDecompilerClient() : respond = ((r, _) async => '// ${r.engine.name} ${r.className}');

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
    final request = (engine: engine, className: className, classes: classes.keys.toSet(), priority: priority);
    requests.add(request);
    librarySets.add(libraries);
    return respond(request, cancel);
  }

  @override
  Future<void> close() async => closed = true;
}
