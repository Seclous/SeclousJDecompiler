import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/inspection_repo.dart';

final class LoadArchivesUseCase {
  final InspectionRepo _repo;
  const LoadArchivesUseCase(this._repo);

  Future<List<ArchiveListItemEntity>> call() => _repo.loadArchives();
}

final class LoadArchiveUseCase {
  final InspectionRepo _repo;
  const LoadArchiveUseCase(this._repo);

  Future<ArchiveDetailEntity> call(String sha256) => _repo.loadArchive(sha256);
}

final class LoadArchiveContentUseCase {
  final InspectionRepo _repo;
  const LoadArchiveContentUseCase(this._repo);

  Future<ArchiveContentEntity> call(String sha256) => _repo.loadContent(sha256);
}

final class ReadEntryUseCase {
  final InspectionRepo _repo;
  const ReadEntryUseCase(this._repo);

  Future<EntryContentEntity> call(String sha256, ArchiveEntryEntity entry) => _repo.readEntry(sha256, entry);
}

final class LoadClassUseCase {
  final InspectionRepo _repo;
  const LoadClassUseCase(this._repo);

  Future<ClassInfoEntity> call(String sha256, ArchiveEntryEntity entry) => _repo.loadClass(sha256, entry);
}
