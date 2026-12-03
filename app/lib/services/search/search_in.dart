/// A row of `search_names` (see `SearchSchema`).
final class NameRowIn {
  final String archiveSha256;

  /// `SearchSchema.name*`.
  final int kind;
  final String name;
  final String path;
  final String? detail;

  const NameRowIn({
    required this.archiveSha256,
    required this.kind,
    required this.name,
    required this.path,
    this.detail,
  });
}

/// One location of an archive.
final class ArchiveLocationIn {
  final String sha256;
  final String path;

  const ArchiveLocationIn({required this.sha256, required this.path});
}

/// A searchable document without its text.
final class DocRefIn {
  final int id;
  final String archiveSha256;
  final String entryName;

  /// `SearchSchema.doc*`.
  final int kind;

  const DocRefIn({required this.id, required this.archiveSha256, required this.entryName, required this.kind});
}

/// How much of a search scope is in the index.
final class SearchCoverageIn {
  final int archiveCount;
  final int indexedCount;

  const SearchCoverageIn({required this.archiveCount, required this.indexedCount});
}
