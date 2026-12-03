// Calls a service extension (e.g. ext.flutter.debugDumpSemanticsTreeInTraversalOrder) on the running app
// and prints its `data` (or the whole result) to stdout. No packages needed: run with the SDK's dart.exe.
//
// Usage: dart run vm_service_call.dart ws://127.0.0.1:PORT/TOKEN=/ws <extension> [key=value ...]
import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('usage: vm_service_call.dart <ws-uri> <extension> [key=value ...]');
    exit(64);
  }
  final ws = await WebSocket.connect(args[0]);
  final pending = <String, Completer<Map<String, dynamic>>>{};
  var nextId = 0;
  ws.listen((message) {
    final json = jsonDecode(message as String) as Map<String, dynamic>;
    pending.remove('${json['id']}')?.complete(json);
  });

  Future<Map<String, dynamic>> call(String method, [Map<String, Object?> params = const {}]) {
    final id = '${++nextId}';
    final completer = pending[id] = Completer();
    ws.add(jsonEncode({'jsonrpc': '2.0', 'id': id, 'method': method, 'params': params}));
    return completer.future.timeout(const Duration(seconds: 30));
  }

  final extra = {
    for (final kv in args.skip(2))
      if (kv.contains('=')) kv.substring(0, kv.indexOf('=')): kv.substring(kv.indexOf('=') + 1),
  };
  final vm = await call('getVM');
  var found = false;
  for (final isolate in (vm['result']['isolates'] as List).cast<Map<String, dynamic>>()) {
    final response = await call(args[1], {'isolateId': isolate['id'], ...extra});
    if (response['error'] != null) {
      stderr.writeln('${isolate['name']}: ${response['error']['message']}');
      continue;
    }
    final result = response['result'] as Map<String, dynamic>;
    stdout.write(result['data'] ?? const JsonEncoder.withIndent('  ').convert(result));
    found = true;
    break;
  }
  await ws.close();
  if (!found) exit(1);
}
