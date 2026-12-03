/// What to find in file contents (F7.2, F7.4).
final class TextQuery {
  final String text;
  final bool matchCase;
  final bool wholeWords;

  /// [text] is a regular expression; otherwise it is literal, with `*` matching anything within a line.
  final bool regex;

  const TextQuery(this.text, {this.matchCase = false, this.wholeWords = false, this.regex = false});

  TextQuery copyWith({String? text, bool? matchCase, bool? wholeWords, bool? regex}) => TextQuery(
    text ?? this.text,
    matchCase: matchCase ?? this.matchCase,
    wholeWords: wholeWords ?? this.wholeWords,
    regex: regex ?? this.regex,
  );

  @override
  bool operator ==(Object other) =>
      other is TextQuery &&
      other.text == text &&
      other.matchCase == matchCase &&
      other.wholeWords == wholeWords &&
      other.regex == regex;

  @override
  int get hashCode => Object.hash(text, matchCase, wholeWords, regex);
}

/// The matches of a [TextMatcher] on one line: its 1-based number, its text and the matched ranges in it.
final class TextLineMatch {
  final int line;
  final String text;

  /// Offset of the line in the whole text.
  final int offset;
  final List<(int, int)> ranges;

  const TextLineMatch({required this.line, required this.text, required this.offset, required this.ranges});
}

/// A compiled [TextQuery]. Matches never span lines.
final class TextMatcher {
  final TextQuery query;
  final RegExp regExp;

  /// Substrings every matching text contains (lower-cased; for an index lookup).
  final List<String> fragments;

  const TextMatcher._(this.query, this.regExp, this.fragments);

  /// Throws [FormatException] for an empty query or an invalid regular expression.
  factory TextMatcher.compile(TextQuery query) {
    final text = query.text;
    if (text.isEmpty || (!query.regex && text.replaceAll('*', '').isEmpty)) {
      throw const FormatException('Empty query');
    }
    final String source;
    final List<String> fragments;
    if (query.regex) {
      source = text;
      fragments = regexLiterals(text);
    } else {
      final pieces = text.split('*');
      source = pieces.map(RegExp.escape).join('.*?');
      fragments = [
        for (final p in pieces)
          if (p.isNotEmpty) p,
      ];
    }
    final bounded = query.wholeWords ? r'(?<![\w])(?:' + source + r')(?![\w])' : source;
    final regExp = RegExp(bounded, caseSensitive: query.matchCase, unicode: true);
    return TextMatcher._(query, regExp, [for (final f in fragments) f.toLowerCase()]);
  }

  /// Literal runs every match of the regular expression [pattern] contains (conservative: none when the pattern
  /// has an alternation; groups and a character followed by a quantifier are left out).
  static List<String> regexLiterals(String pattern) {
    if (pattern.contains('|')) return const [];
    final runs = <String>[];
    final run = StringBuffer();
    var depth = 0;
    void end() {
      if (run.isNotEmpty && depth == 0) runs.add(run.toString());
      run.clear();
    }

    void dropLast() {
      final s = run.toString();
      run
        ..clear()
        ..write(s.isEmpty ? '' : s.substring(0, s.length - 1));
    }

    for (var i = 0; i < pattern.length; i++) {
      final c = pattern[i];
      if (c == r'\') {
        if (i + 1 >= pattern.length) break;
        final next = pattern[++i];
        if (RegExp(r'[A-Za-z0-9]').hasMatch(next)) {
          end(); // \d, \w, \b, \n, \1, …
        } else {
          run.write(next);
        }
      } else if (c == '*' || c == '?' || c == '{') {
        dropLast();
        end();
        if (c == '{') {
          final close = pattern.indexOf('}', i);
          if (close > i) i = close;
        }
      } else if (c == '+') {
        end();
      } else if (c == '[') {
        end();
        var j = i + 1;
        if (j < pattern.length && pattern[j] == ']') j++;
        while (j < pattern.length && pattern[j] != ']') {
          if (pattern[j] == r'\') j++;
          j++;
        }
        i = j;
        // A quantifier after the class makes nothing optional that is in a run.
      } else if (c == '(') {
        end();
        depth++;
      } else if (c == ')') {
        end();
        if (depth > 0) depth--;
      } else if ('.^\$'.contains(c)) {
        end();
      } else {
        run.write(c);
      }
    }
    end();
    return runs;
  }

  /// Matches in [text], line by line; at most [limit] lines. Empty matches don't count.
  List<TextLineMatch> matchLines(String text, {int limit = 1 << 30}) {
    final result = <TextLineMatch>[];
    var offset = 0;
    var line = 1;
    while (offset <= text.length && result.length < limit) {
      var end = text.indexOf('\n', offset);
      if (end < 0) end = text.length;
      var lineEnd = end;
      if (lineEnd > offset && text.codeUnitAt(lineEnd - 1) == 0x0D) lineEnd--;
      final lineText = text.substring(offset, lineEnd);
      final ranges = [
        for (final m in regExp.allMatches(lineText))
          if (m.end > m.start) (m.start, m.end),
      ];
      if (ranges.isNotEmpty) result.add(TextLineMatch(line: line, text: lineText, offset: offset, ranges: ranges));
      if (end >= text.length) break;
      offset = end + 1;
      line++;
    }
    return result;
  }

  /// All matches in [text] as ranges of the whole text (find bar).
  List<(int, int)> matchRanges(String text) => [
    for (final l in matchLines(text))
      for (final r in l.ranges) (l.offset + r.$1, l.offset + r.$2),
  ];
}
