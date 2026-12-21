/// A link between two classes made by a configuration file (F12.6), class names in internal form (`com/acme/Foo`).
final class ConfigLinkIn {
  /// 1-based line of the file that makes the link.
  final int line;
  final String from;
  final String to;

  const ConfigLinkIn({required this.line, required this.from, required this.to});

  @override
  bool operator ==(Object other) => other is ConfigLinkIn && other.line == line && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(line, from, to);

  @override
  String toString() => 'ConfigLinkIn($line: $from -> $to)';
}

/// Reads the class-to-class links of configuration files (F12.6), pure Dart and lenient: malformed files give
/// what could be read, never an error.
///
/// - `META-INF/services/<I>` (also below `WEB-INF/classes/` / `BOOT-INF/classes/`): I → each listed implementation.
/// - `ejb-jar.xml`: home / remote / local / business interface → the bean's `ejb-class`.
/// - Spring XML (a `<beans>` file of the Spring namespace): a bean's class → the classes of the beans it references
///   (`ref="…"` attributes, `<ref bean="…"/>`, `<idref bean="…"/>`, `p:` / `c:` namespace `…-ref` attributes) and
///   of its inner beans; bean names include `name` aliases and `<alias>` elements.
abstract final class ConfigLinks {
  static final _servicesFile = RegExp(r'(^|/)META-INF/services/[^/]+$');
  static final _javaName = RegExp(r'^[A-Za-z_$][\w$]*(\.[A-Za-z_$][\w$]*)*$');

  /// `true` if [entryName] may hold links ([read] decides by content for XML files).
  static bool isConfigFile(String entryName) =>
      _servicesFile.hasMatch(entryName) || entryName.toLowerCase().endsWith('.xml');

  /// The links of the file [entryName] with content [text].
  static List<ConfigLinkIn> read(String entryName, String text) {
    final List<ConfigLinkIn> links;
    if (_servicesFile.hasMatch(entryName)) {
      links = _services(entryName, text);
    } else if (!entryName.toLowerCase().endsWith('.xml')) {
      return const [];
    } else if (entryName == 'ejb-jar.xml' || entryName.endsWith('/ejb-jar.xml')) {
      links = _ejbJar(text);
    } else if (text.contains('<beans') && text.contains('springframework.org/schema/beans')) {
      links = _spring(text);
    } else {
      return const [];
    }
    return [
      for (final link in {...links})
        if (link.from != link.to) link,
    ];
  }

  /// Internal name of a dotted Java class name, or `null` if [value] is none.
  static String? _internal(String? value) {
    final name = value?.trim();
    if (name == null || name.isEmpty || !_javaName.hasMatch(name)) return null;
    return name.replaceAll('.', '/');
  }

  static List<ConfigLinkIn> _services(String entryName, String text) {
    final service = _internal(entryName.substring(entryName.lastIndexOf('/') + 1));
    if (service == null) return const [];
    final links = <ConfigLinkIn>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i];
      final hash = line.indexOf('#');
      if (hash >= 0) line = line.substring(0, hash);
      if (_internal(line) case final implementation?) {
        links.add(ConfigLinkIn(line: i + 1, from: service, to: implementation));
      }
    }
    return links;
  }

  static final _beanBlock = RegExp(
    r'<((?:[\w.-]+:)?(?:session|entity|message-driven))\b[^>]*>(.*?)</\1\s*>',
    dotAll: true,
  );
  static final _ejbInterfaces = ['home', 'remote', 'local-home', 'local', 'business-local', 'business-remote'];

  static List<ConfigLinkIn> _ejbJar(String text) {
    final lines = _LineIndex(_withoutComments(text));
    final links = <ConfigLinkIn>[];
    for (final block in _beanBlock.allMatches(lines.text)) {
      final body = block.group(2)!;
      final bodyStart = block.start + block.group(0)!.indexOf(body);
      final ejbClass = _internal(_elementText(body, 'ejb-class')?.$1);
      if (ejbClass == null) continue;
      for (final element in _ejbInterfaces) {
        for (final match in _elements(body, element)) {
          if (_internal(match.$1) case final interface?) {
            links.add(ConfigLinkIn(line: lines.lineAt(bodyStart + match.$2), from: interface, to: ejbClass));
          }
        }
      }
    }
    return links;
  }

  /// Text and offset of the first `<name>text</name>` in [xml] (any namespace prefix).
  static (String, int)? _elementText(String xml, String name) {
    final matches = _elements(xml, name);
    return matches.isEmpty ? null : matches.first;
  }

  static List<(String, int)> _elements(String xml, String name) => [
    for (final m in RegExp('<(?:[\\w.-]+:)?${RegExp.escape(name)}\\b[^>/]*>([^<]*)</').allMatches(xml))
      (m.group(1)!, m.start),
  ];

  static final _tag = RegExp(r'''<(/?)([\w.:-]+)((?:[^>"']|"[^"]*"|'[^']*')*?)(/?)>''');
  static final _attribute = RegExp(r'''([\w.:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''');

  static List<ConfigLinkIn> _spring(String text) {
    final lines = _LineIndex(_withoutComments(text));
    final classOf = <String, String>{}; // bean name -> class
    final aliases = <String, String>{};
    final refs = <(String from, String bean, int line)>[];
    final inner = <ConfigLinkIn>[];
    final stack = <String?>[]; // classes of the open <bean> elements (null: no class attribute)

    for (final tag in _tag.allMatches(lines.text)) {
      final closing = tag.group(1)!.isNotEmpty;
      final name = tag.group(2)!;
      final local = name.substring(name.lastIndexOf(':') + 1);
      final selfClosing = tag.group(4)!.isNotEmpty;
      final line = lines.lineAt(tag.start);
      if (closing) {
        if (local == 'bean' && stack.isNotEmpty) stack.removeLast();
        continue;
      }
      final attributes = <String, String>{
        for (final a in _attribute.allMatches(tag.group(3)!)) a.group(1)!: a.group(2) ?? a.group(3)!,
      };
      final owner = stack.lastWhere((c) => c != null, orElse: () => null);
      if (local == 'alias') {
        if ((attributes['name'], attributes['alias']) case (final target?, final alias?)) aliases[alias] = target;
        continue;
      }
      if (local == 'bean') {
        final beanClass = _internal(attributes['class']);
        if (beanClass != null) {
          for (final beanName in [
            ?attributes['id'],
            ...?attributes['name']?.split(RegExp(r'[,;\s]+')).where((n) => n.isNotEmpty),
          ]) {
            classOf[beanName] = beanClass;
          }
          if (owner != null) inner.add(ConfigLinkIn(line: line, from: owner, to: beanClass));
        }
        final from = beanClass ?? owner;
        if (from != null) {
          attributes.forEach((key, value) {
            if (key.endsWith('-ref') && (key.startsWith('p:') || key.startsWith('c:'))) refs.add((from, value, line));
          });
        }
        if (!selfClosing) stack.add(beanClass);
        continue;
      }
      if (owner == null) continue;
      for (final key in const ['ref', 'key-ref', 'value-ref']) {
        if (attributes[key] case final bean?) refs.add((owner, bean, line));
      }
      if ((local == 'ref' || local == 'idref') && attributes['bean'] != null) {
        refs.add((owner, attributes['bean']!, line));
      }
    }

    String? resolve(String bean) {
      var name = bean.trim();
      for (var i = 0; i < 16 && aliases.containsKey(name); i++) {
        name = aliases[name]!;
      }
      return classOf[name];
    }

    return [
      ...inner,
      for (final (from, bean, line) in refs)
        if (resolve(bean) case final to?) ConfigLinkIn(line: line, from: from, to: to),
    ];
  }

  /// [xml] with comments replaced by spaces (line breaks kept, so offsets and lines stay right).
  static String _withoutComments(String xml) =>
      xml.replaceAllMapped(RegExp(r'<!--.*?-->', dotAll: true), (m) => m.group(0)!.replaceAll(RegExp(r'[^\n]'), ' '));
}

/// Line numbers of offsets in a text.
final class _LineIndex {
  final String text;
  final List<int> _starts = [0];

  _LineIndex(this.text) {
    for (var i = 0; i < text.length; i++) {
      if (text.codeUnitAt(i) == 0x0A) _starts.add(i + 1);
    }
  }

  /// 1-based line of [offset].
  int lineAt(int offset) {
    var low = 0;
    var high = _starts.length - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (_starts[mid] <= offset) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low + 1;
  }
}
