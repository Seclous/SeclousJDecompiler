/// Class-file major version ↔ Java release.
abstract final class JavaVersion {
  /// `52` → `8`, `65` → `21`, `48` → `1.4`, `45` → `1.1`.
  static String fromMajor(int major) {
    if (major >= 49) return '${major - 44}';
    if (major >= 45) return '1.${major - 44}';
    return '?';
  }

  /// `8`, `17–21`, or `null` if there are no classes.
  static String? range(int? minMajor, int? maxMajor) {
    if (minMajor == null || maxMajor == null) return null;
    final min = fromMajor(minMajor);
    return minMajor == maxMajor ? min : '$min–${fromMajor(maxMajor)}';
  }
}
