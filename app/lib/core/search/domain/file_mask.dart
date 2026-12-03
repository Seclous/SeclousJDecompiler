/// A file mask of Find in Files (F7.2): comma-separated globs (`*` = anything, `?` = one character), a leading
/// `!` excludes. Case-insensitive. A glob with a `/` matches the whole entry path, otherwise the file name. A class
/// file also matches as `.java` (`*.java` finds decompiled sources). An empty mask matches everything.
final class FileMask {
  final String text;
  final List<_Glob> _includes;
  final List<_Glob> _excludes;

  FileMask._(this.text, this._includes, this._excludes);

  factory FileMask.parse(String text) {
    final includes = <_Glob>[];
    final excludes = <_Glob>[];
    for (final raw in text.split(',')) {
      final part = raw.trim();
      if (part.isEmpty || part == '!') continue;
      if (part.startsWith('!')) {
        excludes.add(_Glob(part.substring(1).trim()));
      } else {
        includes.add(_Glob(part));
      }
    }
    return FileMask._(text.trim(), includes, excludes);
  }

  bool get isEmpty => _includes.isEmpty && _excludes.isEmpty;

  bool matches(String entryName) {
    final names = [
      entryName,
      if (entryName.toLowerCase().endsWith('.class')) '${entryName.substring(0, entryName.length - 6)}.java',
    ];
    bool any(List<_Glob> globs) => globs.any((g) => names.any(g.matches));
    if (_excludes.isNotEmpty && any(_excludes)) return false;
    return _includes.isEmpty || any(_includes);
  }
}

final class _Glob {
  final bool _path;
  final RegExp _regExp;

  _Glob(String glob)
    : _path = glob.contains('/'),
      _regExp = RegExp(
        '^${glob.split('').map((c) => switch (c) {
          '*' => glob.contains('/') ? '[^/]*' : '.*',
          '?' => '.',
          _ => RegExp.escape(c),
        }).join()}\$',
        caseSensitive: false,
      );

  bool matches(String entryName) {
    if (_path) return _regExp.hasMatch(entryName) || _regExp.hasMatch('/$entryName');
    return _regExp.hasMatch(entryName.substring(entryName.lastIndexOf('/') + 1));
  }
}
