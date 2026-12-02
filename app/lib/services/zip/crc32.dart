import 'dart:typed_data';

/// Incremental CRC-32 (IEEE 802.3, as used by ZIP).
final class Crc32 {
  static final Uint32List _table = _buildTable();

  var _crc = 0xFFFFFFFF;

  /// Adds [bytes] to the checksum.
  void add(List<int> bytes) {
    final table = _table;
    var crc = _crc;
    for (var i = 0; i < bytes.length; i++) {
      crc = table[(crc ^ bytes[i]) & 0xFF] ^ (crc >> 8);
    }
    _crc = crc;
  }

  /// The checksum of everything added so far.
  int get value => _crc ^ 0xFFFFFFFF;

  /// CRC-32 of [bytes].
  static int of(List<int> bytes) => (Crc32()..add(bytes)).value;

  static Uint32List _buildTable() {
    final table = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = c & 1 != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
      }
      table[n] = c;
    }
    return table;
  }
}
