/// The bytes are not a readable ZIP archive (corrupt, truncated) or an entry cannot be decoded.
final class ZipFormatException implements Exception {
  final String message;

  const ZipFormatException(this.message);

  @override
  String toString() => 'ZipFormatException: $message';
}

/// The archive is readable but uses something this reader doesn't support (encryption,
/// compression methods other than stored/deflate, multi-disk archives).
final class ZipUnsupportedException implements Exception {
  final String message;

  const ZipUnsupportedException(this.message);

  @override
  String toString() => 'ZipUnsupportedException: $message';
}
