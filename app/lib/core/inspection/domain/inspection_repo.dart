import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';

/// Read-only view into the scanned archives of the open workspace (F3).
abstract interface class InspectionRepo {
  /// Every archive location of the last scan, in scan order.
  Future<List<ArchiveListItemEntity>> loadArchives();

  /// What the workspace knows about the archive [sha256] (no archive I/O).
  Future<ArchiveDetailEntity> loadArchive(String sha256);

  /// Entries and metadata files, read from the archive itself.
  Future<ArchiveContentEntity> loadContent(String sha256);

  /// The bytes of [entry] (up to a limit).
  Future<EntryContentEntity> readEntry(String sha256, ArchiveEntryEntity entry);

  /// [entry] parsed as a class file.
  Future<ClassInfoEntity> loadClass(String sha256, ArchiveEntryEntity entry);
}
