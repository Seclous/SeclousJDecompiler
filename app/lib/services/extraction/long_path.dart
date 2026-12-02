import 'dart:io';

/// Paths for `dart:io` calls that may exceed Windows' `MAX_PATH` (arc42 §4: `\\?\` long paths).
///
/// Dart creates and reads long paths on Windows, but e.g. directory listings and recursive deletes
/// fail without the `\\?\` prefix, so the extraction root goes through [of] and every path below it
/// is joined onto the prefixed root.
abstract final class LongPath {
  /// [absolutePath] with the `\\?\` (or `\\?\UNC\`) prefix on Windows; unchanged elsewhere.
  /// [isWindows] only exists for tests.
  static String of(String absolutePath, {bool? isWindows}) {
    if (!(isWindows ?? Platform.isWindows)) return absolutePath;
    if (absolutePath.startsWith(r'\\?\')) return absolutePath;
    // The prefix disables normalization, so separators must be backslashes.
    final path = absolutePath.replaceAll('/', r'\');
    if (path.startsWith(r'\\')) return '\\\\?\\UNC\\${path.substring(2)}';
    return '\\\\?\\$path';
  }
}
