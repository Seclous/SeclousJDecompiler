import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/inspection/archive_metadata.dart';
import 'package:seclous_jdecompiler/services/scan/scan_summary_in.dart';

/// One location of an archive for the archives list (one row per location; duplicates repeat).
final class ArchiveRowIn {
  final int locationId;
  final int? parentLocationId;
  final String sha256;

  /// Display path (`/opt/app.ear!/lib/core.jar`).
  final String path;
  final int depth;
  final String kind;
  final int size;
  final int entryCount;
  final int classCount;
  final int? minClassMajor;
  final int? maxClassMajor;
  final MavenCoordinatesIn? coordinates;
  final bool multiRelease;
  final bool signed;

  /// Locations of the same archive (> 1 for duplicates).
  final int locationCount;

  /// Findings of all jobs tied to the archive.
  final int findingCount;
  final bool extracted;

  const ArchiveRowIn({
    required this.locationId,
    required this.parentLocationId,
    required this.sha256,
    required this.path,
    required this.depth,
    required this.kind,
    required this.size,
    required this.entryCount,
    required this.classCount,
    required this.minClassMajor,
    required this.maxClassMajor,
    required this.coordinates,
    required this.multiRelease,
    required this.signed,
    required this.locationCount,
    required this.findingCount,
    required this.extracted,
  });
}

/// A location of an archive.
final class ArchiveLocationRefIn {
  final int id;
  final String path;
  final int depth;

  const ArchiveLocationRefIn({required this.id, required this.path, required this.depth});
}

/// An archive nested in another one (a child location of its first location).
final class NestedArchiveIn {
  final String sha256;
  final String path;

  /// Entry name inside the containing archive (`WEB-INF/lib/core.jar`).
  final String entryName;
  final String kind;
  final int classCount;

  const NestedArchiveIn({
    required this.sha256,
    required this.path,
    required this.entryName,
    required this.kind,
    required this.classCount,
  });
}

/// Stored extraction state of an archive (F2).
final class ArchiveExtractionIn {
  /// `<workspace>/extracted/<sha256>`.
  final String directory;
  final DateTime extractedAt;
  final int fileCount;
  final int byteCount;
  final int problemCount;

  const ArchiveExtractionIn({
    required this.directory,
    required this.extractedAt,
    required this.fileCount,
    required this.byteCount,
    required this.problemCount,
  });
}

/// What the workspace DB knows about one archive (no archive I/O needed).
final class ArchiveInfoIn {
  final String sha256;
  final String kind;
  final int size;
  final int entryCount;
  final int classCount;
  final Map<int, int> classVersions;
  final MavenCoordinatesIn? coordinates;
  final bool multiRelease;
  final bool signed;

  /// Shallowest first.
  final List<ArchiveLocationRefIn> locations;
  final List<NestedArchiveIn> nested;
  final List<FindingIn> findings;
  final ArchiveExtractionIn? extraction;

  const ArchiveInfoIn({
    required this.sha256,
    required this.kind,
    required this.size,
    required this.entryCount,
    required this.classCount,
    required this.classVersions,
    required this.coordinates,
    required this.multiRelease,
    required this.signed,
    required this.locations,
    required this.nested,
    required this.findings,
    required this.extraction,
  });
}

/// An entry of an archive's central directory.
final class ArchiveEntryIn {
  /// Position in the central directory (identifies the entry even if names repeat).
  final int index;

  /// Original name as stored.
  final String name;
  final bool isDirectory;
  final int size;
  final int compressedSize;
  final int crc32;
  final int method;
  final bool encrypted;

  /// Extraction result: `null` if not extracted (or skipped), otherwise whether the CRC32/size matched.
  final bool? verified;

  const ArchiveEntryIn({
    required this.index,
    required this.name,
    required this.isDirectory,
    required this.size,
    required this.compressedSize,
    required this.crc32,
    required this.method,
    required this.encrypted,
    this.verified,
  });

  ArchiveEntryIn withVerified(bool? verified) => ArchiveEntryIn(
    index: index,
    name: name,
    isDirectory: isDirectory,
    size: size,
    compressedSize: compressedSize,
    crc32: crc32,
    method: method,
    encrypted: encrypted,
    verified: verified,
  );
}

/// A `pom.properties` file of an archive.
final class PomPropertiesIn {
  final String entryName;
  final Map<String, String> properties;
  final MavenCoordinatesIn? coordinates;

  const PomPropertiesIn({required this.entryName, required this.properties, required this.coordinates});
}

/// What is read from the archive itself (central directory + metadata files).
final class ArchiveContentIn {
  final List<ArchiveEntryIn> entries;

  /// Raw `META-INF/MANIFEST.MF` text and its main attributes.
  final String? manifest;
  final Map<String, String> manifestAttributes;
  final List<PomPropertiesIn> pomProperties;

  const ArchiveContentIn({
    required this.entries,
    required this.manifest,
    required this.manifestAttributes,
    required this.pomProperties,
  });
}

/// Bytes of an entry (possibly only the first part of a large one).
final class EntryBytesIn {
  final Uint8List bytes;

  /// Uncompressed size of the whole entry.
  final int totalSize;

  const EntryBytesIn({required this.bytes, required this.totalSize});

  bool get truncated => bytes.length < totalSize;
}

/// The archive's source file no longer matches the scan (size differs or it is gone); rescan needed.
final class ArchiveSourceChangedException implements Exception {
  final String path;

  const ArchiveSourceChangedException(this.path);

  @override
  String toString() => 'ArchiveSourceChangedException: $path';
}
