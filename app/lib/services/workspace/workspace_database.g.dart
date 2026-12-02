// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workspace_database.dart';

// ignore_for_file: type=lint
class $WorkspaceMetaTable extends WorkspaceMeta with TableInfo<$WorkspaceMetaTable, WorkspaceMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkspaceMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workspace_meta';
  @override
  VerificationContext validateIntegrity(Insertable<WorkspaceMetaData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  WorkspaceMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkspaceMetaData(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $WorkspaceMetaTable createAlias(String alias) {
    return $WorkspaceMetaTable(attachedDatabase, alias);
  }
}

class WorkspaceMetaData extends DataClass implements Insertable<WorkspaceMetaData> {
  final String key;
  final String value;
  const WorkspaceMetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  WorkspaceMetaCompanion toCompanion(bool nullToAbsent) {
    return WorkspaceMetaCompanion(key: Value(key), value: Value(value));
  }

  factory WorkspaceMetaData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkspaceMetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key), 'value': serializer.toJson<String>(value)};
  }

  WorkspaceMetaData copyWith({String? key, String? value}) =>
      WorkspaceMetaData(key: key ?? this.key, value: value ?? this.value);
  WorkspaceMetaData copyWithCompanion(WorkspaceMetaCompanion data) {
    return WorkspaceMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceMetaData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is WorkspaceMetaData && other.key == this.key && other.value == this.value);
}

class WorkspaceMetaCompanion extends UpdateCompanion<WorkspaceMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const WorkspaceMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkspaceMetaCompanion.insert({required String key, required String value, this.rowid = const Value.absent()})
    : key = Value(key),
      value = Value(value);
  static Insertable<WorkspaceMetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkspaceMetaCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return WorkspaceMetaCompanion(key: key ?? this.key, value: value ?? this.value, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InputsTable extends Inputs with TableInfo<$InputsTable, InputRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InputsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, path, kind, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inputs';
  @override
  VerificationContext validateIntegrity(Insertable<InputRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InputRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InputRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      addedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $InputsTable createAlias(String alias) {
    return $InputsTable(attachedDatabase, alias);
  }
}

class InputRow extends DataClass implements Insertable<InputRow> {
  final int id;

  /// Absolute, normalized path on the machine that added it.
  final String path;

  /// `file` or `directory`.
  final String kind;
  final DateTime addedAt;
  const InputRow({required this.id, required this.path, required this.kind, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path'] = Variable<String>(path);
    map['kind'] = Variable<String>(kind);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  InputsCompanion toCompanion(bool nullToAbsent) {
    return InputsCompanion(id: Value(id), path: Value(path), kind: Value(kind), addedAt: Value(addedAt));
  }

  factory InputRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InputRow(
      id: serializer.fromJson<int>(json['id']),
      path: serializer.fromJson<String>(json['path']),
      kind: serializer.fromJson<String>(json['kind']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'path': serializer.toJson<String>(path),
      'kind': serializer.toJson<String>(kind),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  InputRow copyWith({int? id, String? path, String? kind, DateTime? addedAt}) =>
      InputRow(id: id ?? this.id, path: path ?? this.path, kind: kind ?? this.kind, addedAt: addedAt ?? this.addedAt);
  InputRow copyWithCompanion(InputsCompanion data) {
    return InputRow(
      id: data.id.present ? data.id.value : this.id,
      path: data.path.present ? data.path.value : this.path,
      kind: data.kind.present ? data.kind.value : this.kind,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InputRow(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, path, kind, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InputRow &&
          other.id == this.id &&
          other.path == this.path &&
          other.kind == this.kind &&
          other.addedAt == this.addedAt);
}

class InputsCompanion extends UpdateCompanion<InputRow> {
  final Value<int> id;
  final Value<String> path;
  final Value<String> kind;
  final Value<DateTime> addedAt;
  const InputsCompanion({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  InputsCompanion.insert({
    this.id = const Value.absent(),
    required String path,
    required String kind,
    required DateTime addedAt,
  }) : path = Value(path),
       kind = Value(kind),
       addedAt = Value(addedAt);
  static Insertable<InputRow> custom({
    Expression<int>? id,
    Expression<String>? path,
    Expression<String>? kind,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (path != null) 'path': path,
      if (kind != null) 'kind': kind,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  InputsCompanion copyWith({Value<int>? id, Value<String>? path, Value<String>? kind, Value<DateTime>? addedAt}) {
    return InputsCompanion(
      id: id ?? this.id,
      path: path ?? this.path,
      kind: kind ?? this.kind,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InputsCompanion(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$WorkspaceDatabase extends GeneratedDatabase {
  _$WorkspaceDatabase(QueryExecutor e) : super(e);
  $WorkspaceDatabaseManager get managers => $WorkspaceDatabaseManager(this);
  late final $WorkspaceMetaTable workspaceMeta = $WorkspaceMetaTable(this);
  late final $InputsTable inputs = $InputsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [workspaceMeta, inputs];
  @override
  DriftDatabaseOptions get options => const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$WorkspaceMetaTableCreateCompanionBuilder = WorkspaceMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$WorkspaceMetaTableUpdateCompanionBuilder = WorkspaceMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$WorkspaceMetaTableFilterComposer extends Composer<_$WorkspaceDatabase, $WorkspaceMetaTable> {
  $$WorkspaceMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$WorkspaceMetaTableOrderingComposer extends Composer<_$WorkspaceDatabase, $WorkspaceMetaTable> {
  $$WorkspaceMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$WorkspaceMetaTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $WorkspaceMetaTable> {
  $$WorkspaceMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$WorkspaceMetaTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $WorkspaceMetaTable,
          WorkspaceMetaData,
          $$WorkspaceMetaTableFilterComposer,
          $$WorkspaceMetaTableOrderingComposer,
          $$WorkspaceMetaTableAnnotationComposer,
          $$WorkspaceMetaTableCreateCompanionBuilder,
          $$WorkspaceMetaTableUpdateCompanionBuilder,
          (WorkspaceMetaData, BaseReferences<_$WorkspaceDatabase, $WorkspaceMetaTable, WorkspaceMetaData>),
          WorkspaceMetaData,
          PrefetchHooks Function()
        > {
  $$WorkspaceMetaTableTableManager(_$WorkspaceDatabase db, $WorkspaceMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkspaceMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkspaceMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkspaceMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => WorkspaceMetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => WorkspaceMetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkspaceMetaTable, WorkspaceMetaData>(table),
                  BaseReferences<_$WorkspaceDatabase, $WorkspaceMetaTable, WorkspaceMetaData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WorkspaceMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $WorkspaceMetaTable,
      WorkspaceMetaData,
      $$WorkspaceMetaTableFilterComposer,
      $$WorkspaceMetaTableOrderingComposer,
      $$WorkspaceMetaTableAnnotationComposer,
      $$WorkspaceMetaTableCreateCompanionBuilder,
      $$WorkspaceMetaTableUpdateCompanionBuilder,
      (WorkspaceMetaData, BaseReferences<_$WorkspaceDatabase, $WorkspaceMetaTable, WorkspaceMetaData>),
      WorkspaceMetaData,
      PrefetchHooks Function()
    >;
typedef $$InputsTableCreateCompanionBuilder = InputsCompanion Function({
  Value<int> id,
  required String path,
  required String kind,
  required DateTime addedAt,
});
typedef $$InputsTableUpdateCompanionBuilder = InputsCompanion Function({
  Value<int> id,
  Value<String> path,
  Value<String> kind,
  Value<DateTime> addedAt,
});

class $$InputsTableFilterComposer extends Composer<_$WorkspaceDatabase, $InputsTable> {
  $$InputsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));
}

class $$InputsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $InputsTable> {
  $$InputsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));
}

class $$InputsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $InputsTable> {
  $$InputsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt => $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$InputsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $InputsTable,
          InputRow,
          $$InputsTableFilterComposer,
          $$InputsTableOrderingComposer,
          $$InputsTableAnnotationComposer,
          $$InputsTableCreateCompanionBuilder,
          $$InputsTableUpdateCompanionBuilder,
          (InputRow, BaseReferences<_$WorkspaceDatabase, $InputsTable, InputRow>),
          InputRow,
          PrefetchHooks Function()
        > {
  $$InputsTableTableManager(_$WorkspaceDatabase db, $InputsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$InputsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$InputsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$InputsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> path = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<DateTime> addedAt = const Value.absent(),
          }) => InputsCompanion(id: id, path: path, kind: kind, addedAt: addedAt),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String path,
            required String kind,
            required DateTime addedAt,
          }) => InputsCompanion.insert(id: id, path: path, kind: kind, addedAt: addedAt),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InputsTable, InputRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $InputsTable, InputRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InputsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $InputsTable,
      InputRow,
      $$InputsTableFilterComposer,
      $$InputsTableOrderingComposer,
      $$InputsTableAnnotationComposer,
      $$InputsTableCreateCompanionBuilder,
      $$InputsTableUpdateCompanionBuilder,
      (InputRow, BaseReferences<_$WorkspaceDatabase, $InputsTable, InputRow>),
      InputRow,
      PrefetchHooks Function()
    >;

class $WorkspaceDatabaseManager {
  final _$WorkspaceDatabase _db;
  $WorkspaceDatabaseManager(this._db);
  $$WorkspaceMetaTableTableManager get workspaceMeta => $$WorkspaceMetaTableTableManager(_db, _db.workspaceMeta);
  $$InputsTableTableManager get inputs => $$InputsTableTableManager(_db, _db.inputs);
}
