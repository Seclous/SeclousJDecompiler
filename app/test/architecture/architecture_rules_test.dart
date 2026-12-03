import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Enforces the layering from docs/arc42/05-building-block-view.md and the offline constraint (TC3).
void main() {
  final importPattern = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

  Iterable<File> dartFiles(String dir) =>
      Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  List<String> importsOf(File file) =>
      importPattern.allMatches(file.readAsStringSync()).map((m) => m.group(1)!).toList();

  String rel(File f) => p.relative(f.path).replaceAll(r'\', '/');

  Map<String, List<String>> violations(Iterable<File> files, bool Function(String import) isForbidden) {
    return {
      for (final file in files)
        if (importsOf(file).where(isForbidden).isNotEmpty) rel(file): importsOf(file).where(isForbidden).toList(),
    };
  }

  test('domain layer is pure Dart and depends on nothing but domain/common', () {
    final domainFiles = dartFiles('lib/core').where((f) => rel(f).contains('/domain/'));
    final result = violations(
      domainFiles,
      (i) =>
          i.startsWith('package:flutter') ||
          i.startsWith('package:material_ui') ||
          i.startsWith('package:flutter_riverpod') ||
          i.contains('/data/') ||
          i.contains('/state/') ||
          i.contains('/presentation/') ||
          i.contains('/services/'),
    );
    expect(result, isEmpty);
  });

  test('presentation never imports data or services', () {
    final result = violations(
      dartFiles('lib/presentation'),
      (i) => i.contains('/services/') || RegExp(r'/core/[^/]+/data/').hasMatch(i),
    );
    expect(result, isEmpty);
  });

  test('services do not depend on core features, state or presentation', () {
    final result = violations(
      dartFiles('lib/services'),
      (i) => i.contains('/presentation/') || RegExp(r'/core/(?!common/)').hasMatch(i),
    );
    expect(result, isEmpty);
  });

  test('no network packages (offline constraint TC3)', () {
    const forbidden = ['http', 'dio', 'web_socket_channel', 'grpc', 'http2', 'socket_io_client'];
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final found = forbidden.where((pkg) => RegExp('^\\s+$pkg:', multiLine: true).hasMatch(pubspec));
    expect(found, isEmpty);
  });

  test('lib/ does not use dart:io networking classes', () {
    final pattern = RegExp(r'\b(HttpClient|Socket|ServerSocket|RawSocket|WebSocket|HttpServer)\b');
    final offenders = dartFiles('lib')
        .where((f) => !rel(f).startsWith('lib/l10n/generated/'))
        .where((f) => pattern.hasMatch(f.readAsStringSync()))
        .map(rel)
        .toList();
    expect(offenders, isEmpty);
  });

  test('presentation uses AppTooltip, not Tooltip (OverlayPortal semantics workaround, arc42 TD-1)', () {
    final pattern = RegExp(r'(?<![A-Za-z_])Tooltip\(');
    final offenders = dartFiles('lib/presentation')
        .where((f) => !rel(f).endsWith('common/widgets/popup_owner.dart'))
        .where((f) => pattern.hasMatch(f.readAsStringSync()))
        .map(rel)
        .toList();
    expect(offenders, isEmpty, reason: 'Use AppTooltip (popup_owner.dart) so each tooltip owns a semantics node.');
  });
}
