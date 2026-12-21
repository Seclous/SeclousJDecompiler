import 'dart:convert';
import 'dart:io';

import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';
import 'package:seclous_jdecompiler/services/extraction/long_path.dart';
import 'package:seclous_jdecompiler/services/inspection/archive_opener.dart';
import 'package:seclous_jdecompiler/services/search/search_data_builder.dart';
import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';
import 'package:seclous_jdecompiler/services/xref/config_links.dart';
import 'package:seclous_jdecompiler/services/xref/platform_packages.dart';
import 'package:seclous_jdecompiler/services/xref/xref_in.dart';
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Reads the classes of the archives in an index plan (F6.1) and hands every finished archive to
/// [onArchive] (synchronous; runs inside a background isolate).
///
/// Each container is opened once: nested archives are read from their already open parent (in memory,
/// or via a temporary file in [tempDirectory] when large). Inputs are only read. Multi-release copies
/// (`META-INF/versions/…`) and module descriptors are not indexed; encrypted or damaged entries are
/// skipped (the scan reported them), unparsable class files become `classFileCorrupt` findings.
final class ArchiveIndexer {
  static const maxClassBytes = 64 * 1024 * 1024;
  static const _progressInterval = Duration(milliseconds: 100);
  static const _yieldInterval = Duration(milliseconds: 30);
  static const _accModule = 0x8000;

  final ArchiveOpener _opener;
  final void Function(IndexedArchiveIn archive) onArchive;
  final void Function(IndexProgressIn progress) onProgress;
  final bool Function() isCancelled;

  ArchiveIndexer({
    required String tempDirectory,
    required this.onArchive,
    required this.onProgress,
    required this.isCancelled,
  }) : _opener = ArchiveOpener(tempDirectory: tempDirectory);

  var _done = 0;
  var _total = 0;
  var _classes = 0;
  final _sinceProgress = Stopwatch();
  final _sinceYield = Stopwatch();

  /// Indexes the marked nodes below [roots]; returns the number of archives processed.
  Future<int> run(List<IndexNodeIn> roots) async {
    _total = roots.fold(0, (sum, r) => sum + r.indexCount);
    _sinceProgress.start();
    _sinceYield.start();
    for (final root in roots) {
      await _checkpoint();
      await _visitRoot(root);
    }
    _progress(null, force: true);
    return _done;
  }

  /// Lets the event loop run (cancel messages) and throws if the run was cancelled.
  Future<void> _checkpoint() async {
    if (_sinceYield.elapsed >= _yieldInterval) {
      await Future<void>.delayed(Duration.zero);
      _sinceYield.reset();
    }
    if (isCancelled()) throw StateError('Index cancelled');
  }

  void _progress(String? path, {bool force = false}) {
    if (!force && _sinceProgress.elapsed < _progressInterval) return;
    _sinceProgress.reset();
    onProgress(
      IndexProgressIn(archivesDone: _done, archivesTotal: _total, classesIndexed: _classes, currentPath: path),
    );
  }

  Future<void> _visitRoot(IndexNodeIn root) async {
    final FileByteSource bytes;
    try {
      bytes = FileByteSource.open(LongPath.of(root.filePath!));
    } on FileSystemException catch (e) {
      _changed(root, e.message);
      return;
    }
    try {
      if (bytes.length != root.size) {
        _changed(root, 'Size ${bytes.length} instead of ${root.size}');
        return;
      }
      await _visit(root, bytes);
    } finally {
      bytes.close();
    }
  }

  /// The file changed since the scan: the archive and everything below it is left for a rescan.
  void _changed(IndexNodeIn node, String detail) {
    if (node.index) {
      onArchive(
        IndexedArchiveIn(
          sha256: node.sha256,
          indexed: false,
          findings: [IndexFindingIn(kind: FindingKindIn.archiveChanged, path: node.displayPath, detail: detail)],
        ),
      );
    }
    _done += node.indexCount;
    _progress(node.displayPath);
  }

  Future<void> _visit(IndexNodeIn node, ByteSource bytes) async {
    final ZipReader reader;
    try {
      reader = ZipReader.open(bytes);
    } on ZipFormatException {
      _unreadable(node);
      return;
    } on ZipUnsupportedException {
      _unreadable(node);
      return;
    }
    if (node.index) {
      _progress(node.displayPath, force: true);
      onArchive(await _index(node, reader));
      _done++;
      _progress(node.displayPath, force: true);
    }
    for (final child in node.children) {
      await _checkpoint();
      final ByteSource childBytes;
      try {
        childBytes = _opener.openEntry(reader, child.entryName!);
      } on ZipFormatException {
        _unreadable(child);
        continue;
      } on ZipUnsupportedException {
        _unreadable(child);
        continue;
      }
      try {
        await _visit(child, childBytes);
      } finally {
        childBytes.close();
      }
    }
  }

  /// An archive the scan already reported as unreadable: indexed without classes, so that it doesn't
  /// stay pending forever. Nothing below it can be reached.
  void _unreadable(IndexNodeIn node) {
    if (node.index) onArchive(IndexedArchiveIn(sha256: node.sha256, indexed: true));
    _done += node.indexCount;
  }

  Future<IndexedArchiveIn> _index(IndexNodeIn node, ZipReader reader) async {
    final nameIndexes = <String, int>{};
    final names = <List<Object>>[];
    final classes = <List<Object>>[];
    final refs = <List<int>>[];
    final configLinks = <List<Object>>[];
    final findings = <IndexFindingIn>[];
    final search = SearchDataBuilder(reader.entries.where((e) => !e.isDirectory).map((e) => e.name));

    int intern(String name) => nameIndexes.putIfAbsent(name, () {
      names.add([name, if (isPlatformClass(name)) 1 else 0]);
      return names.length - 1;
    });

    for (final entry in reader.entries) {
      if (entry.isDirectory) continue;
      search.addFile(entry.name);
      if (!isIndexedClassEntry(entry.name)) {
        if (entry.isEncrypted || !entry.isSupportedMethod || !SearchDataBuilder.mayBeText(entry.name)) continue;
        if (entry.uncompressedSize > SearchDataBuilder.maxTextBytes) continue;
        await _checkpoint();
        try {
          final bytes = reader.readAll(entry);
          search.addText(entry.name, bytes);
          if (ConfigLinks.isConfigFile(entry.name)) {
            if (SearchDataBuilder.decodeText(bytes) case final text?) {
              for (final link in ConfigLinks.read(entry.name, text)) {
                configLinks.add([entry.name, link.line, intern(link.from), intern(link.to)]);
              }
            }
          }
        } on ZipFormatException {
          // Damaged entry: the scan reported it.
        }
        continue;
      }
      if (entry.isEncrypted || !entry.isSupportedMethod || entry.uncompressedSize > maxClassBytes) continue;
      await _checkpoint();

      final ClassReferencesIn parsed;
      try {
        parsed = ClassFileParser.parseReferences(reader.readAll(entry));
      } on ZipFormatException {
        continue;
      } on ClassFileFormatException catch (e) {
        findings.add(
          IndexFindingIn(
            kind: FindingKindIn.classFileCorrupt,
            path: '${node.displayPath}!/${entry.name}',
            detail: e.message,
          ),
        );
        continue;
      }
      if (parsed.accessFlags & _accModule != 0) continue;
      search.addClass(entry.name, parsed);

      final classIndex = classes.length;
      classes.add([entry.name, intern(parsed.thisClass), parsed.accessFlags, parsed.major]);
      final implicit = <String, int>{};
      for (final type in parsed.signatureTypes) {
        implicit[type] = RefFlagsIn.generic;
      }
      for (final string in parsed.strings) {
        final type = ClassFileParser.classNameInString(string);
        if (type == null || type == parsed.thisClass || parsed.types.contains(type)) continue;
        implicit[type] = (implicit[type] ?? 0) | RefFlagsIn.reflection;
      }
      final named = {for (final string in parsed.strings) ?ClassFileParser.classNameInString(string)};
      for (final type in parsed.types) {
        final flags =
            (parsed.supertypes.contains(type) ? RefFlagsIn.inheritance : 0) |
            (parsed.annotationTypes.contains(type) ? RefFlagsIn.annotation : 0) |
            (parsed.typeUses.contains(type) ? RefFlagsIn.typeUse : 0) |
            (named.contains(type) ? RefFlagsIn.reflection : 0);
        refs.add([classIndex, RefKindIn.type, intern(type), -1, -1, 1, flags]);
      }
      implicit.forEach((type, flags) {
        refs.add([classIndex, RefKindIn.implicitType, intern(type), -1, -1, 1, flags]);
      });
      for (final m in parsed.members) {
        refs.add([
          classIndex,
          m.kind == MemberRefKindIn.field ? 1 : 2,
          intern(m.owner),
          intern(m.name),
          intern(m.descriptor),
          parsed.useCounts[m] ?? 1,
        ]);
      }
      _classes++;
      _progress(node.displayPath);
    }

    return IndexedArchiveIn(
      sha256: node.sha256,
      indexed: true,
      classCount: classes.length,
      refCount: refs.where((r) => r[1] != RefKindIn.implicitType).length,
      namesJson: jsonEncode(names),
      classesJson: jsonEncode(classes),
      refsJson: jsonEncode(refs),
      configLinksJson: jsonEncode(configLinks),
      searchNamesJson: jsonEncode(search.names),
      searchDocsJson: jsonEncode(search.docs),
      findings: findings,
    );
  }

  /// Class files that are indexed: not multi-release copies (`META-INF/versions/<n>/…`, also below
  /// `WEB-INF/classes/` or `BOOT-INF/classes/`).
  static bool isIndexedClassEntry(String name) =>
      name.endsWith('.class') && !name.startsWith('META-INF/versions/') && !name.contains('/META-INF/versions/');
}
