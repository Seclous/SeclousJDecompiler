import 'dart:convert';

import 'package:seclous_jdecompiler/services/zip/crc32.dart';

/// Assigns every entry of one archive a portable on-disk path (F2.3, decision log "on-disk names").
///
/// The result is the same on every OS, so a workspace can be copied between Windows and Linux (QS3):
///
/// * Characters that are illegal somewhere (`<>:"|?*\`, control characters) and the escape character
///   `%` itself are percent-encoded as UTF-8 (`a:b` → `a%3Ab`). `/` is the only separator.
/// * Windows device names (`CON`, `aux.class`, `COM1.txt`, …) get their first letter encoded
///   (`%43ON.class`); trailing dots/spaces, `.` segments and empty segments are encoded too
///   (`%2E`, `%20`, `%_`).
/// * Paths are compared case-insensitively: entries that would clash on a case-insensitive file
///   system (`a.class` vs `A.class`), a file and a directory of the same name, or duplicate names get a
///   counter before the extension (`A%~1.class`); directories that differ only in case share the
///   first spelling.
/// * Segments longer than [maxSegmentBytes] UTF-8 bytes are shortened and get a hash of the original
///   (`<prefix>%#1a2b3c4d.class`).
///
/// `%~`, `%#` and `%_` cannot come from encoding (it always produces `%` + two hex digits), so escaped
/// names never collide with names that only look similar. The original↔disk mapping is stored in the
/// DB; the UI only shows original names.
final class DiskNameAllocator {
  /// Most file systems allow 255 bytes/UTF-16 units per name; this leaves room for a counter.
  static const maxSegmentBytes = 240;

  static final _reserved = {
    'CON', 'PRN', 'AUX', 'NUL', r'CONIN$', r'CONOUT$', r'CLOCK$', //
    for (final n in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '¹', '²', '³']) ...['COM$n', 'LPT$n'],
  };

  /// Case-folded disk path → the disk path as allocated and whether it is a directory.
  final _taken = <String, (String, bool)>{};

  /// Allocates the disk path (relative, `/`-separated) for [name] (a ZIP entry name; a trailing `/`
  /// marks a directory). Must not be called with zip-slip names (`..` segments, absolute paths).
  String allocate(String name, {bool isDirectory = false}) {
    final trimmed = name.endsWith('/') ? name.substring(0, name.length - 1) : name;
    final segments = trimmed.split('/');
    var path = '';
    for (final (i, segment) in segments.indexed) {
      final escaped = escapeSegment(segment);
      path = i == segments.length - 1 && !isDirectory ? _file(path, escaped) : _directory(path, escaped);
    }
    return path;
  }

  String _directory(String parent, String escaped) {
    for (var n = 0; ; n++) {
      final candidate = _join(parent, _withCounter(escaped, n));
      final existing = _taken[_fold(candidate)];
      if (existing == null) {
        _taken[_fold(candidate)] = (candidate, true);
        return candidate;
      }
      if (existing.$2) return existing.$1;
    }
  }

  String _file(String parent, String escaped) {
    for (var n = 0; ; n++) {
      final candidate = _join(parent, _withCounter(escaped, n));
      if (!_taken.containsKey(_fold(candidate))) {
        _taken[_fold(candidate)] = (candidate, false);
        return candidate;
      }
    }
  }

  static String _join(String parent, String segment) => parent.isEmpty ? segment : '$parent/$segment';

  /// Over-approximates case-insensitive file systems (NTFS upcase table, ext4/APFS casefold).
  static String _fold(String path) => path.toLowerCase().toUpperCase();

  static String _withCounter(String segment, int n) {
    if (n == 0) return segment;
    final dot = segment.lastIndexOf('.');
    return dot > 0 ? '${segment.substring(0, dot)}%~$n${segment.substring(dot)}' : '$segment%~$n';
  }

  /// The portable on-disk form of one name segment (without collision handling).
  static String escapeSegment(String segment) {
    if (segment.isEmpty) return '%_';
    if (segment == '.' || segment == '..') return '%2E' * segment.length;

    final out = StringBuffer();
    for (final rune in segment.runes) {
      if (_mustEncode(rune)) {
        _encode(out, rune);
      } else {
        out.writeCharCode(rune);
      }
    }
    var result = out.toString();

    // Windows drops trailing dots and spaces. The last character is a literal one (encodings end in hex).
    if (result.endsWith('.') || result.endsWith(' ')) {
      result = '${result.substring(0, result.length - 1)}${_hex(result.codeUnitAt(result.length - 1))}';
    }
    final base = result.split('.').first.trimRight().toUpperCase();
    if (_reserved.contains(base)) result = '${_hex(result.codeUnitAt(0))}${result.substring(1)}';
    if (utf8.encode(result).length > maxSegmentBytes) result = _shorten(result, segment);
    return result;
  }

  static bool _mustEncode(int rune) =>
      rune < 0x20 || rune == 0x7F || const [0x25, 0x3C, 0x3E, 0x3A, 0x22, 0x7C, 0x3F, 0x2A, 0x5C].contains(rune);

  static void _encode(StringBuffer out, int rune) {
    for (final byte in utf8.encode(String.fromCharCode(rune))) {
      out.write(_hex(byte));
    }
  }

  static String _hex(int byte) => '%${byte.toRadixString(16).toUpperCase().padLeft(2, '0')}';

  /// Keeps a short extension, shortens the rest and appends a hash of the original segment.
  static String _shorten(String escaped, String original) {
    final hash = Crc32.of(utf8.encode(original)).toRadixString(16).padLeft(8, '0');
    final dot = escaped.lastIndexOf('.');
    final extension = dot > 0 && escaped.length - dot <= 16 ? escaped.substring(dot) : '';
    final marker = '%#$hash$extension';
    final budget = maxSegmentBytes - utf8.encode(marker).length;

    final stem = extension.isEmpty ? escaped : escaped.substring(0, dot);
    final prefix = StringBuffer();
    var bytes = 0;
    for (final rune in stem.runes) {
      final size = utf8.encode(String.fromCharCode(rune)).length;
      if (bytes + size > budget) break;
      prefix.writeCharCode(rune);
      bytes += size;
    }
    var kept = prefix.toString();
    // Don't cut an encoding (`%3A`) in half.
    final percent = kept.lastIndexOf('%');
    if (percent >= 0 && percent > kept.length - 3) kept = kept.substring(0, percent);
    return '$kept$marker';
  }
}
