/// Engine that produced a decompiled source.
enum DecompilerEngine {
  vineflower,

  /// Fallback after Vineflower failed or timed out (F4.5).
  cfr,

  /// Both failed; there is only an error.
  none,
}

/// The decompiled source of a class (F4.2). Nested classes are shown as part of their top-level class.
final class DecompiledSourceEntity {
  /// Entry name of the top-level class that was decompiled.
  final String entryName;
  final DecompilerEngine engine;

  /// `null` if both engines failed.
  final String? source;

  /// Vineflower's error if CFR was used; both errors if both failed (raw decompiler output).
  final String? error;
  final DateTime decompiledAt;

  const DecompiledSourceEntity({
    required this.entryName,
    required this.engine,
    required this.decompiledAt,
    this.source,
    this.error,
  });

  bool get failed => source == null;
}
