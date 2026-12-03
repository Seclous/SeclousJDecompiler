/// A match of a [NameMatcher]: how good it is and which ranges `[start, end)` of the name matched.
final class NameMatch {
  final int score;
  final List<(int, int)> ranges;

  const NameMatch(this.score, this.ranges);
}

/// Matches names like the JetBrains *Go to* popups (F7.1): case-insensitive; a pattern matches anywhere as a
/// substring, or by camel humps (`StrUt` → `StringUtils`, `NPE` → `NullPointerException`: each upper-case letter,
/// digit or separator starts a hump that must match the start of a word, in order); `*` matches anything.
///
/// Better matches score higher: exact name, then prefix, camel humps from the start, a word start, camel humps
/// elsewhere, any substring; wildcard patterns rank below.
final class NameMatcher {
  final String pattern;
  final List<String> _segments;
  final bool _wildcard;

  NameMatcher(this.pattern)
    : _segments = pattern.split('*').where((s) => s.isNotEmpty).toList(),
      _wildcard = pattern.contains('*');

  bool get isEmpty => _segments.isEmpty;

  static const _separators = '._\$-/ :';

  /// Humps of [segment]: a new hump starts at every upper-case letter, at a digit after a non-digit and at a
  /// separator.
  static List<String> humps(String segment) {
    final result = <String>[];
    var start = 0;
    for (var i = 1; i < segment.length; i++) {
      final c = segment[i];
      final previous = segment[i - 1];
      final upper = _isUpper(c);
      final digit = _isDigit(c) && !_isDigit(previous);
      if (upper || digit || _separators.contains(c)) {
        result.add(segment.substring(start, i));
        start = i;
      }
    }
    result.add(segment.substring(start));
    return result;
  }

  /// Substrings every match contains (for an index lookup): the humps of each segment.
  List<String> get fragments => [
    for (final s in _segments)
      for (final h in humps(s)) h.toLowerCase(),
  ];

  /// Every match starts with this (case-insensitive), or `''` when a match may start anywhere: the first hump of
  /// a pattern that doesn't start with `*`.
  String get prefix => _wildcard && pattern.startsWith('*') || _segments.isEmpty ? '' : humps(_segments.first).first;

  static bool _isUpper(String c) => c.toUpperCase() == c && c.toLowerCase() != c;
  static bool _isLower(String c) => c.toLowerCase() == c && c.toUpperCase() != c;
  static bool _isDigit(String c) => c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;

  /// `true` if a word starts at [i] of [name]: the first character, an upper-case letter after a lower-case
  /// letter or digit, the last upper-case letter of an acronym followed by a lower-case one (`XMLParser` → `P`), a
  /// digit after a non-digit, or a character after a separator.
  static bool isWordStart(String name, int i) {
    if (i == 0) return true;
    final c = name[i];
    final previous = name[i - 1];
    if (_separators.contains(previous)) return true;
    if (_isUpper(c)) {
      if (!_isUpper(previous)) return true;
      return i + 1 < name.length && _isLower(name[i + 1]);
    }
    return _isDigit(c) && !_isDigit(previous);
  }

  /// Matches [name]; `null` if it doesn't.
  NameMatch? match(String name) {
    if (_segments.isEmpty) return const NameMatch(0, []);
    final lower = name.toLowerCase();
    if (!_wildcard) return _single(name, lower, _segments.single);

    final ranges = <(int, int)>[];
    var from = 0;
    for (final segment in _segments) {
      final found = _find(name, lower, segment, from);
      if (found == null) return null;
      ranges.addAll(found.ranges);
      from = found.ranges.last.$2;
    }
    final anchored = !pattern.startsWith('*') && ranges.first.$1 == 0;
    return NameMatch(200 + (anchored ? 100 : 0), ranges);
  }

  NameMatch? _single(String name, String lower, String segment) {
    final s = segment.toLowerCase();
    if (lower == s) return NameMatch(name == segment ? 1010 : 1000, [(0, name.length)]);
    if (lower.startsWith(s)) return NameMatch(name.startsWith(segment) ? 810 : 800, [(0, s.length)]);
    final camel = _camel(name, lower, segment, 0);
    if (camel != null && camel.first.$1 == 0) return NameMatch(600, camel);
    var index = lower.indexOf(s);
    while (index >= 0) {
      if (isWordStart(name, index)) return NameMatch(500, [(index, index + s.length)]);
      index = lower.indexOf(s, index + 1);
    }
    if (camel != null) return NameMatch(400, camel);
    index = lower.indexOf(s);
    return index < 0 ? null : NameMatch(300, [(index, index + s.length)]);
  }

  /// The first match of [segment] at or after [from]: a substring, else camel humps.
  ({List<(int, int)> ranges})? _find(String name, String lower, String segment, int from) {
    final index = lower.indexOf(segment.toLowerCase(), from);
    if (index >= 0) return (ranges: [(index, index + segment.length)]);
    final camel = _camel(name, lower, segment, from);
    return camel == null ? null : (ranges: camel);
  }

  /// Camel-hump match of [segment] at or after [from]: each hump matches the start of a word, in order; the
  /// earliest possible placement.
  static List<(int, int)>? _camel(String name, String lower, String segment, int from) {
    final parts = humps(segment);
    if (parts.length < 2) return null;
    final ranges = <(int, int)>[];
    var position = from;
    for (final hump in parts) {
      final h = hump.toLowerCase();
      var found = -1;
      for (var i = position; i + h.length <= name.length; i++) {
        if (isWordStart(name, i) && lower.startsWith(h, i)) {
          found = i;
          break;
        }
      }
      if (found < 0) return null;
      ranges.add((found, found + h.length));
      position = found + h.length;
    }
    return ranges;
  }
}
