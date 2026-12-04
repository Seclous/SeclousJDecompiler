import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';

abstract interface class FindingsRepo {
  /// All findings of the open workspace, newest first.
  Future<List<FindingItemEntity>> loadAll();
}

final class LoadFindingsUseCase {
  final FindingsRepo _repo;
  const LoadFindingsUseCase(this._repo);

  Future<List<FindingItemEntity>> call() => _repo.loadAll();
}
