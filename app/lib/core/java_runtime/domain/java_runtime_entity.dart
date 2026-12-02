/// Where a Java runtime was found (F4.1 order: configured path → `JAVA_HOME` → `PATH`).
enum JavaRuntimeSource { configured, javaHome, path }

/// The Java runtime the decompiler uses.
final class JavaRuntimeEntity {
  /// Absolute path of the `java` executable.
  final String executable;

  /// Java home (parent of `bin/`).
  final String home;

  /// As reported by `java -version` (`21.0.1`).
  final String version;

  /// Feature release (`21`).
  final int feature;

  /// `javap` exists next to `java` (a JDK; needed for the bytecode view, F5.2).
  final bool hasJavap;
  final JavaRuntimeSource source;

  const JavaRuntimeEntity({
    required this.executable,
    required this.home,
    required this.version,
    required this.feature,
    required this.hasJavap,
    required this.source,
  });
}
