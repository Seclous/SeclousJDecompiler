/// A detected Java runtime.
final class JavaRuntimeIn {
  /// Absolute path of the `java` executable.
  final String executable;

  /// Java home (parent of `bin/`).
  final String home;

  /// As printed by `java -version` (`21.0.1`, `1.8.0_392`).
  final String version;

  /// Feature release (`21`, `8`).
  final int feature;

  /// `javap` next to `java` (JDK, not just a JRE), or `null`.
  final String? javap;

  /// Where it was found.
  final JavaSourceIn source;

  const JavaRuntimeIn({
    required this.executable,
    required this.home,
    required this.version,
    required this.feature,
    required this.source,
    this.javap,
  });
}

/// Where a Java runtime came from (F4.1 order: configured → `JAVA_HOME` → `PATH`).
enum JavaSourceIn { configured, javaHome, path }
