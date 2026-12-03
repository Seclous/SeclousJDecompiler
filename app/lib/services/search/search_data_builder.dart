import 'dart:convert';
import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/decompilation/class_groups.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';

/// Collects the search index rows of one archive while it is indexed (F7; runs in the index isolate):
///
/// * [names]: `[kind, name, path, detail]` per file (name = file name, path = entry name), class (name = simple
///   name with nested classes dotted, path = entry name, detail = qualified name) and declared field / method
///   (name, path = entry name of its class, detail = descriptor). Anonymous and local classes are left out.
/// * [docs]: `[entryName, kind, groupEntry, content]` per text entry (binaries skipped) and per class file (its
///   string constants, one per line with line breaks escaped, then its member names; `groupEntry` = the top-level
///   class whose decompiled source replaces it once decompiled).
final class SearchDataBuilder {
  /// Text entries larger than this are not indexed.
  static const maxTextBytes = 4 * 1024 * 1024;

  static const _binaryExtensions = {
    'class',
    'jar',
    'war',
    'ear',
    'zip',
    'jmod',
    'aar',
    'sar',
    'rar',
    'nar',
    'hpi',
    'jpi',
    'gz',
    'tgz',
    'bz2',
    'xz',
    '7z',
    'png',
    'jpg',
    'jpeg',
    'gif',
    'bmp',
    'ico',
    'icns',
    'webp',
    'tif',
    'tiff',
    'ttf',
    'otf',
    'woff',
    'woff2',
    'eot',
    'so',
    'dll',
    'dylib',
    'jnilib',
    'exe',
    'bin',
    'dat',
    'ser',
    'jks',
    'p12',
    'pfx',
    'keystore',
    'der',
    'pdf',
    'mp3',
    'wav',
    'ogg',
    'mp4',
    'avi',
    'mov',
    'swf',
    'sqlite',
    'db',
    'pyc',
    'kotlin_module',
    'kotlin_builtins',
    'nbm',
    'res',
    'lib',
    'o',
    'a',
  };

  final Set<String> _classEntries;
  final names = <List<Object?>>[];
  final docs = <List<Object?>>[];

  SearchDataBuilder(Iterable<String> entryNames) : _classEntries = entryNames.where(ClassGroups.isClassEntry).toSet();

  /// `false` for entries whose extension says they are binary (not read at all).
  static bool mayBeText(String entryName) {
    final slash = entryName.lastIndexOf('/');
    final base = entryName.substring(slash + 1);
    final dot = base.lastIndexOf('.');
    return dot < 0 || !_binaryExtensions.contains(base.substring(dot + 1).toLowerCase());
  }

  /// The text of [bytes], or `null` for binary content: NUL or other control characters (except tab, line feed,
  /// form feed, carriage return, escape) in the first 8 KiB. Valid UTF-8 is decoded as such, anything else as
  /// ISO-8859-1 (classic `.properties` files).
  static String? decodeText(Uint8List bytes) {
    final probe = bytes.length < 8192 ? bytes.length : 8192;
    for (var i = 0; i < probe; i++) {
      final b = bytes[i];
      if (b < 0x20 && b != 0x09 && b != 0x0A && b != 0x0C && b != 0x0D && b != 0x1B) return null;
    }
    var start = 0;
    if (bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF) start = 3; // BOM
    final body = Uint8List.sublistView(bytes, start);
    try {
      return utf8.decode(body);
    } on FormatException {
      return latin1.decode(body);
    }
  }

  void addFile(String entryName) {
    final slash = entryName.lastIndexOf('/');
    names.add([SearchSchema.nameFile, entryName.substring(slash + 1), entryName, null]);
  }

  void addText(String entryName, Uint8List bytes) {
    final text = decodeText(bytes);
    if (text == null || text.isEmpty) return;
    docs.add([entryName, SearchSchema.docText, null, text]);
  }

  void addClass(String entryName, ClassReferencesIn parsed) {
    final internal = parsed.thisClass;
    final slash = internal.lastIndexOf('/');
    final simple = internal.substring(slash + 1);
    final local = simple.split(r'$').skip(1).any((s) => s.isEmpty || _startsWithDigit(s));
    if (!local) {
      final dotted = simple.replaceAll(r'$', '.');
      final package = slash < 0 ? '' : internal.substring(0, slash).replaceAll('/', '.');
      names.add([SearchSchema.nameClass, dotted, entryName, package.isEmpty ? dotted : '$package.$dotted']);
      for (final m in parsed.declared) {
        if (m.name == '<init>') continue;
        names.add([
          m.kind == MemberRefKindIn.field ? SearchSchema.nameField : SearchSchema.nameMethod,
          m.name,
          entryName,
          m.descriptor,
        ]);
      }
    }
    final lines = [
      for (final s in parsed.strings) escapeLine(s),
      for (final m in parsed.declared)
        if (m.name != '<init>') m.name,
    ];
    if (lines.isEmpty) return;
    docs.add([
      entryName,
      SearchSchema.docConstants,
      ClassGroups.topLevelOf(entryName, _classEntries),
      lines.join('\n'),
    ]);
  }

  /// A string constant on one line, its line breaks and tabs written as in Java source.
  static String escapeLine(String value) =>
      value.replaceAll('\\', r'\\').replaceAll('\n', r'\n').replaceAll('\r', r'\r').replaceAll('\t', r'\t');

  static bool _startsWithDigit(String s) {
    final c = s.codeUnitAt(0);
    return c >= 0x30 && c <= 0x39;
  }
}
