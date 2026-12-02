import 'dart:io';

import 'package:path/path.dart' as p;

/// Real Java installations for the tests tagged `java` (arc42 §8: skipped when none is available).
///
/// `SJD_TEST_JAVA_HOME` (≥ 17) and `SJD_TEST_OLD_JAVA_HOME` (< 17) win; otherwise the usual install folders
/// are searched and classified by the `JAVA_VERSION` in each home's `release` file.
abstract final class TestJava {
  static final String? modernHome = _find('SJD_TEST_JAVA_HOME', (feature) => feature >= 17);
  static final String? oldHome = _find('SJD_TEST_OLD_JAVA_HOME', (feature) => feature < 17);

  static String? get modernExecutable => modernHome == null ? null : executableOf(modernHome!);
  static String? get oldExecutable => oldHome == null ? null : executableOf(oldHome!);

  /// Skip reasons for `test(..., skip: ...)`.
  static Object get skipWithoutModern => modernHome == null ? 'No Java ≥ 17 installed' : false;
  static Object get skipWithoutOld => oldHome == null ? 'No Java < 17 installed' : false;

  static String executableOf(String home) => p.join(home, 'bin', Platform.isWindows ? 'java.exe' : 'java');

  static String? _find(String variable, bool Function(int feature) accept) {
    final fromEnv = Platform.environment[variable];
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    final roots = Platform.isWindows
        ? [r'C:\Program Files\Eclipse Adoptium', r'C:\Program Files\Java', r'C:\Program Files\Microsoft']
        : ['/usr/lib/jvm'];
    for (final root in roots) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      for (final home in dir.listSync().whereType<Directory>()) {
        final feature = featureOf(home.path);
        if (feature != null && accept(feature) && File(executableOf(home.path)).existsSync()) return home.path;
      }
    }
    return null;
  }

  /// Feature release from `<home>/release` (`JAVA_VERSION="11.0.2"` → 11, `"1.8.0_392"` → 8).
  static int? featureOf(String home) {
    final release = File(p.join(home, 'release'));
    if (!release.existsSync()) return null;
    final match = RegExp(r'^JAVA_VERSION="([^"]+)"', multiLine: true).firstMatch(release.readAsStringSync());
    if (match == null) return null;
    final version = match.group(1)!;
    final normalized = version.startsWith('1.') ? version.substring(2) : version;
    return int.tryParse(RegExp(r'^\d+').stringMatch(normalized) ?? '');
  }
}
