import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';

/// An entry of an archive (central-directory order).
final class ArchiveEntryEntity {
  /// Position in the central directory; identifies the entry even if names repeat.
  final int index;

  /// Original name as stored (`com/acme/Foo.class`, `META-INF/`).
  final String name;
  final bool isDirectory;
  final int size;
  final int compressedSize;
  final int crc32;

  /// ZIP compression method (0 stored, 8 deflated).
  final int method;
  final bool encrypted;

  /// `null` if not extracted, otherwise whether the extracted bytes matched the CRC32/size.
  final bool? verified;

  const ArchiveEntryEntity({
    required this.index,
    required this.name,
    this.isDirectory = false,
    this.size = 0,
    this.compressedSize = 0,
    this.crc32 = 0,
    this.method = 8,
    this.encrypted = false,
    this.verified,
  });

  @override
  bool operator ==(Object other) =>
      other is ArchiveEntryEntity &&
      other.index == index &&
      other.name == name &&
      other.size == size &&
      other.crc32 == crc32 &&
      other.verified == verified;

  @override
  int get hashCode => Object.hash(index, name, size, crc32, verified);

  static const _archiveExtensions = {'jar', 'war', 'ear', 'zip', 'jmod', 'aar', 'sar', 'rar', 'nar', 'hpi', 'jpi'};
  static final _versioned = RegExp(r'^META-INF/versions/(\d+)/(.*)$');

  bool get isClass => !isDirectory && name.toLowerCase().endsWith('.class');

  /// By extension only (the scan decides by magic bytes which entries really are archives).
  bool get looksLikeArchive {
    final dot = baseName.lastIndexOf('.');
    return !isDirectory && dot > 0 && _archiveExtensions.contains(baseName.substring(dot + 1).toLowerCase());
  }

  /// Last path segment (`Foo.class`; `META-INF` for `META-INF/`).
  String get baseName {
    final trimmed = name.endsWith('/') ? name.substring(0, name.length - 1) : name;
    final slash = trimmed.lastIndexOf('/');
    return slash < 0 ? trimmed : trimmed.substring(slash + 1);
  }

  /// Java release of a multi-release entry (`META-INF/versions/21/…` → 21), otherwise `null`.
  int? get release {
    final match = _versioned.firstMatch(name);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  /// Class name in source form (`com.acme.Foo`, `com.acme.Foo$Inner`); multi-release prefixes are dropped.
  String get className {
    final path = _versioned.firstMatch(name)?.group(2) ?? name;
    final withoutExtension = path.toLowerCase().endsWith('.class') ? path.substring(0, path.length - 6) : path;
    return withoutExtension.replaceAll('/', '.');
  }

  /// Package of a class entry (`com.acme`; empty for the default package).
  String get packageName {
    final cls = className;
    final dot = cls.lastIndexOf('.');
    return dot < 0 ? '' : cls.substring(0, dot);
  }

  /// Simple class name (`Foo`, `Foo$Inner`).
  String get simpleClassName {
    final cls = className;
    return cls.substring(cls.lastIndexOf('.') + 1);
  }
}

/// A `pom.properties` file.
final class PomPropertiesEntity {
  final String entryName;
  final Map<String, String> properties;
  final MavenCoordinatesEntity? coordinates;

  const PomPropertiesEntity({required this.entryName, required this.properties, this.coordinates});
}

/// What is read from an archive itself (F3.1): its entries and metadata files.
final class ArchiveContentEntity {
  final List<ArchiveEntryEntity> entries;

  /// Raw `META-INF/MANIFEST.MF` (`null` if there is none) and its main attributes.
  final String? manifest;
  final Map<String, String> manifestAttributes;
  final List<PomPropertiesEntity> pomProperties;

  const ArchiveContentEntity({
    required this.entries,
    this.manifest,
    this.manifestAttributes = const {},
    this.pomProperties = const [],
  });

  Iterable<ArchiveEntryEntity> get classEntries => entries.where((e) => e.isClass);

  int get fileCount => entries.where((e) => !e.isDirectory).length;

  /// Uncompressed size of all files.
  int get uncompressedSize => entries.fold(0, (sum, e) => sum + e.size);

  /// Class count per package (multi-release copies not counted), most classes first.
  List<(String, int)> get packages {
    final counts = <String, int>{};
    for (final e in classEntries) {
      if (e.release != null) continue;
      counts[e.packageName] = (counts[e.packageName] ?? 0) + 1;
    }
    return counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  }

  /// Java releases with `META-INF/versions/<N>/` entries, ascending.
  List<int> get releases => ({for (final e in entries) ?e.release}.toList()..sort());

  /// `META-INF/*.SF|RSA|DSA|EC` entries (JAR signing).
  List<String> get signatureFiles => [
    for (final e in entries)
      if (RegExp(r'^META-INF/[^/]+\.(SF|RSA|DSA|EC)$', caseSensitive: false).hasMatch(e.name)) e.name,
  ];

  /// Value of manifest attribute [name] (case-insensitive).
  String? manifestAttribute(String name) {
    final lower = name.toLowerCase();
    for (final MapEntry(:key, :value) in manifestAttributes.entries) {
      if (key.toLowerCase() == lower) return value;
    }
    return null;
  }

  /// Extracted files that did not match their checksum.
  int get unverifiedCount => entries.where((e) => e.verified == false).length;

  /// `true` if any entry carries an extraction result.
  bool get hasVerification => entries.any((e) => e.verified != null);
}
