/// Tables of the search index (F7, schema v9), created with plain SQL: drift has no FTS5 table support.
///
/// * `search_names`: one row per file, class, field and method of an indexed archive (Go to File / Search
///   Everywhere, F7.1); `search_names_fts` is a contentless FTS5 trigram index over its `name` and `path`.
/// * `search_docs`: one searchable text per file (Find in Files, F7.2/F7.3): a text entry, the string constants and
///   member names of a class file, or a decompiled source (its text stays in `decompiled_classes`).
///   `search_docs_fts` is a contentless FTS5 trigram index over the text.
///
/// The FTS rows are kept in sync by triggers: deleting a row deletes its FTS row, and decompiled sources enter or
/// leave the index with their `decompiled_classes` row.
abstract final class SearchSchema {
  /// `search_names.kind`.
  static const nameFile = 0;
  static const nameClass = 1;
  static const nameField = 2;
  static const nameMethod = 3;

  /// `search_docs.kind`.
  static const docText = 0;
  static const docConstants = 1;
  static const docSource = 2;

  static const statements = [
    '''
    CREATE TABLE IF NOT EXISTS search_names (
      id INTEGER PRIMARY KEY,
      archive_sha256 TEXT NOT NULL,
      kind INTEGER NOT NULL,
      name TEXT NOT NULL COLLATE NOCASE,
      path TEXT NOT NULL,
      detail TEXT
    )''',
    'CREATE INDEX IF NOT EXISTS search_names_archive ON search_names (archive_sha256)',
    'CREATE INDEX IF NOT EXISTS search_names_name ON search_names (name)',
    '''
    CREATE VIRTUAL TABLE IF NOT EXISTS search_names_fts
    USING fts5(name, path, content='', contentless_delete=1, tokenize='trigram')''',
    '''
    CREATE TRIGGER IF NOT EXISTS search_names_ai AFTER INSERT ON search_names BEGIN
      INSERT INTO search_names_fts (rowid, name, path) VALUES (new.id, new.name, new.path);
    END''',
    '''
    CREATE TRIGGER IF NOT EXISTS search_names_ad AFTER DELETE ON search_names BEGIN
      DELETE FROM search_names_fts WHERE rowid = old.id;
    END''',
    '''
    CREATE TABLE IF NOT EXISTS search_docs (
      id INTEGER PRIMARY KEY,
      archive_sha256 TEXT NOT NULL,
      entry_name TEXT NOT NULL,
      kind INTEGER NOT NULL,
      group_entry TEXT,
      content TEXT
    )''',
    'CREATE INDEX IF NOT EXISTS search_docs_entry ON search_docs (archive_sha256, entry_name)',
    '''
    CREATE VIRTUAL TABLE IF NOT EXISTS search_docs_fts
    USING fts5(text, content='', contentless_delete=1, tokenize='trigram')''',
    '''
    CREATE TRIGGER IF NOT EXISTS search_docs_ai AFTER INSERT ON search_docs BEGIN
      INSERT INTO search_docs_fts (rowid, text) VALUES (new.id, COALESCE(new.content,
        (SELECT source FROM decompiled_classes WHERE archive_sha256 = new.archive_sha256 AND entry_name = new.entry_name),
        ''));
    END''',
    '''
    CREATE TRIGGER IF NOT EXISTS search_docs_ad AFTER DELETE ON search_docs BEGIN
      DELETE FROM search_docs_fts WHERE rowid = old.id;
    END''',
    '''
    CREATE TRIGGER IF NOT EXISTS decompiled_classes_search_ai AFTER INSERT ON decompiled_classes BEGIN
      DELETE FROM search_docs WHERE archive_sha256 = new.archive_sha256 AND entry_name = new.entry_name AND kind = $docSource;
      INSERT INTO search_docs (archive_sha256, entry_name, kind, group_entry)
      SELECT new.archive_sha256, new.entry_name, $docSource, new.entry_name WHERE new.source IS NOT NULL;
    END''',
    '''
    CREATE TRIGGER IF NOT EXISTS decompiled_classes_search_au AFTER UPDATE ON decompiled_classes BEGIN
      DELETE FROM search_docs WHERE archive_sha256 = old.archive_sha256 AND entry_name = old.entry_name AND kind = $docSource;
      INSERT INTO search_docs (archive_sha256, entry_name, kind, group_entry)
      SELECT new.archive_sha256, new.entry_name, $docSource, new.entry_name WHERE new.source IS NOT NULL;
    END''',
    '''
    CREATE TRIGGER IF NOT EXISTS decompiled_classes_search_ad AFTER DELETE ON decompiled_classes BEGIN
      DELETE FROM search_docs WHERE archive_sha256 = old.archive_sha256 AND entry_name = old.entry_name AND kind = $docSource;
    END''',
  ];

  /// Adds the decompiled sources already cached (a workspace migrated to v9).
  static const indexCachedSources = '''
    INSERT INTO search_docs (archive_sha256, entry_name, kind, group_entry)
    SELECT archive_sha256, entry_name, $docSource, entry_name FROM decompiled_classes WHERE source IS NOT NULL''';
}
