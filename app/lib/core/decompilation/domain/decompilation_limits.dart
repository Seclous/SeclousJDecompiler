/// Decompiler limits (F4.5).
abstract final class DecompilationLimits {
  /// Per engine and class; Vineflower → CFR → failure (QS12).
  static const timeout = Duration(seconds: 30);
}
