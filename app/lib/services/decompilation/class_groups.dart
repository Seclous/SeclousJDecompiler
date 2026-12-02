/// Which class entries are decompiled together: a top-level class and its nested classes
/// (`Foo.class`, `Foo$Bar.class`, `Foo$1.class`) form one group, keyed by the top-level entry.
abstract final class ClassGroups {
  static const _layoutPrefixes = ['BOOT-INF/classes/', 'WEB-INF/classes/'];
  static final _versionPrefix = RegExp(r'^META-INF/versions/\d+/');

  /// `true` for entry names of class files.
  static bool isClassEntry(String entryName) => entryName.endsWith('.class') && !entryName.endsWith('/');

  /// Internal class name of a class entry: without `.class`, Spring Boot / WAR class folders and the
  /// multi-release prefix (`BOOT-INF/classes/com/acme/Foo.class` → `com/acme/Foo`).
  static String internalName(String entryName) {
    var name = entryName.endsWith('.class') ? entryName.substring(0, entryName.length - 6) : entryName;
    name = name.replaceFirst(_versionPrefix, '');
    for (final prefix in _layoutPrefixes) {
      if (name.startsWith(prefix)) return name.substring(prefix.length);
    }
    return name;
  }

  /// The top-level class entry of [entryName]: the shortest `$`-prefix of its simple name that is
  /// itself an entry of [classEntries] (`a/Foo$Bar$1.class` → `a/Foo.class`), else [entryName].
  static String topLevelOf(String entryName, Set<String> classEntries) {
    final slash = entryName.lastIndexOf('/');
    final directory = entryName.substring(0, slash + 1);
    final simple = entryName.substring(slash + 1, entryName.length - (entryName.endsWith('.class') ? 6 : 0));
    for (var i = simple.indexOf(r'$', 1); i > 0; i = simple.indexOf(r'$', i + 1)) {
      final candidate = '$directory${simple.substring(0, i)}.class';
      if (classEntries.contains(candidate)) return candidate;
    }
    return entryName;
  }

  /// Groups [classEntries] by top-level entry (insertion order of the top-level entries; the top-level
  /// entry comes first in its group).
  static Map<String, List<String>> group(Iterable<String> classEntries) {
    final all = classEntries.toSet();
    final groups = <String, List<String>>{};
    for (final entry in all) {
      final top = topLevelOf(entry, all);
      final members = groups.putIfAbsent(top, () => [top]);
      if (entry != top) members.add(entry);
    }
    return groups;
  }
}
