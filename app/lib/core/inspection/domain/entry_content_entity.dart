import 'dart:convert';
import 'dart:typed_data';

/// The bytes of an archive entry (F3.3); large entries only up to a limit.
final class EntryContentEntity {
  final Uint8List bytes;

  /// Uncompressed size of the whole entry.
  final int totalSize;

  const EntryContentEntity({required this.bytes, required this.totalSize});

  /// Only the first part of the entry was read.
  bool get truncated => bytes.length < totalSize;

  /// Looks like text: valid UTF-8 (a sequence cut at the end is fine) without NUL or other control
  /// characters except tab, line feed, carriage return and form feed.
  bool get isText {
    if (bytes.isEmpty) return true;
    for (final b in bytes) {
      if (b == 0 || (b < 0x20 && b != 0x09 && b != 0x0A && b != 0x0C && b != 0x0D) || b == 0x7F) return false;
    }
    try {
      utf8.decode(_withoutCutSequence(bytes));
      return true;
    } on FormatException {
      return false;
    }
  }

  /// The bytes as UTF-8 (malformed sequences replaced).
  String get text => utf8.decode(bytes, allowMalformed: true);

  /// Drops an incomplete UTF-8 sequence at the end (a read that stopped in the middle of a character).
  static Uint8List _withoutCutSequence(Uint8List bytes) {
    for (var back = 1; back <= 3 && back <= bytes.length; back++) {
      final b = bytes[bytes.length - back];
      if (b & 0xC0 == 0x80) continue; // continuation byte
      final needed = b >= 0xF0
          ? 4
          : b >= 0xE0
          ? 3
          : b >= 0xC0
          ? 2
          : 1;
      return needed > back ? Uint8List.sublistView(bytes, 0, bytes.length - back) : bytes;
    }
    return bytes;
  }
}
