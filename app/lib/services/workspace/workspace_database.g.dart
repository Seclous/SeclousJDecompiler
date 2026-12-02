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

class $ArchivesTable extends Archives with TableInfo<$ArchivesTable, ArchiveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _entryCountMeta = const VerificationMeta('entryCount');
  @override
  late final GeneratedColumn<int> entryCount = GeneratedColumn<int>(
    'entry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classCountMeta = const VerificationMeta('classCount');
  @override
  late final GeneratedColumn<int> classCount = GeneratedColumn<int>(
    'class_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minClassMajorMeta = const VerificationMeta('minClassMajor');
  @override
  late final GeneratedColumn<int> minClassMajor = GeneratedColumn<int>(
    'min_class_major',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxClassMajorMeta = const VerificationMeta('maxClassMajor');
  @override
  late final GeneratedColumn<int> maxClassMajor = GeneratedColumn<int>(
    'max_class_major',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sha256, size, kind, entryCount, classCount, minClassMajor, maxClassMajor];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archives';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('size')) {
      context.handle(_sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('entry_count')) {
      context.handle(_entryCountMeta, entryCount.isAcceptableOrUnknown(data['entry_count']!, _entryCountMeta));
    } else if (isInserting) {
      context.missing(_entryCountMeta);
    }
    if (data.containsKey('class_count')) {
      context.handle(_classCountMeta, classCount.isAcceptableOrUnknown(data['class_count']!, _classCountMeta));
    } else if (isInserting) {
      context.missing(_classCountMeta);
    }
    if (data.containsKey('min_class_major')) {
      context.handle(
        _minClassMajorMeta,
        minClassMajor.isAcceptableOrUnknown(data['min_class_major']!, _minClassMajorMeta),
      );
    }
    if (data.containsKey('max_class_major')) {
      context.handle(
        _maxClassMajorMeta,
        maxClassMajor.isAcceptableOrUnknown(data['max_class_major']!, _maxClassMajorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArchiveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sha256'])!,
      size: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      entryCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}entry_count'])!,
      classCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}class_count'])!,
      minClassMajor: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}min_class_major']),
      maxClassMajor: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}max_class_major']),
    );
  }

  @override
  $ArchivesTable createAlias(String alias) {
    return $ArchivesTable(attachedDatabase, alias);
  }
}

class ArchiveRow extends DataClass implements Insertable<ArchiveRow> {
  final int id;
  final String sha256;
  final int size;

  /// `jar`, `war`, `ear`, `zip`, `jmod`, … (display only; detection is by magic bytes).
  final String kind;
  final int entryCount;
  final int classCount;
  final int? minClassMajor;
  final int? maxClassMajor;
  const ArchiveRow({
    required this.id,
    required this.sha256,
    required this.size,
    required this.kind,
    required this.entryCount,
    required this.classCount,
    this.minClassMajor,
    this.maxClassMajor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sha256'] = Variable<String>(sha256);
    map['size'] = Variable<int>(size);
    map['kind'] = Variable<String>(kind);
    map['entry_count'] = Variable<int>(entryCount);
    map['class_count'] = Variable<int>(classCount);
    if (!nullToAbsent || minClassMajor != null) {
      map['min_class_major'] = Variable<int>(minClassMajor);
    }
    if (!nullToAbsent || maxClassMajor != null) {
      map['max_class_major'] = Variable<int>(maxClassMajor);
    }
    return map;
  }

  ArchivesCompanion toCompanion(bool nullToAbsent) {
    return ArchivesCompanion(
      id: Value(id),
      sha256: Value(sha256),
      size: Value(size),
      kind: Value(kind),
      entryCount: Value(entryCount),
      classCount: Value(classCount),
      minClassMajor: minClassMajor == null && nullToAbsent ? const Value.absent() : Value(minClassMajor),
      maxClassMajor: maxClassMajor == null && nullToAbsent ? const Value.absent() : Value(maxClassMajor),
    );
  }

  factory ArchiveRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveRow(
      id: serializer.fromJson<int>(json['id']),
      sha256: serializer.fromJson<String>(json['sha256']),
      size: serializer.fromJson<int>(json['size']),
      kind: serializer.fromJson<String>(json['kind']),
      entryCount: serializer.fromJson<int>(json['entryCount']),
      classCount: serializer.fromJson<int>(json['classCount']),
      minClassMajor: serializer.fromJson<int?>(json['minClassMajor']),
      maxClassMajor: serializer.fromJson<int?>(json['maxClassMajor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sha256': serializer.toJson<String>(sha256),
      'size': serializer.toJson<int>(size),
      'kind': serializer.toJson<String>(kind),
      'entryCount': serializer.toJson<int>(entryCount),
      'classCount': serializer.toJson<int>(classCount),
      'minClassMajor': serializer.toJson<int?>(minClassMajor),
      'maxClassMajor': serializer.toJson<int?>(maxClassMajor),
    };
  }

  ArchiveRow copyWith({
    int? id,
    String? sha256,
    int? size,
    String? kind,
    int? entryCount,
    int? classCount,
    Value<int?> minClassMajor = const Value.absent(),
    Value<int?> maxClassMajor = const Value.absent(),
  }) => ArchiveRow(
    id: id ?? this.id,
    sha256: sha256 ?? this.sha256,
    size: size ?? this.size,
    kind: kind ?? this.kind,
    entryCount: entryCount ?? this.entryCount,
    classCount: classCount ?? this.classCount,
    minClassMajor: minClassMajor.present ? minClassMajor.value : this.minClassMajor,
    maxClassMajor: maxClassMajor.present ? maxClassMajor.value : this.maxClassMajor,
  );
  ArchiveRow copyWithCompanion(ArchivesCompanion data) {
    return ArchiveRow(
      id: data.id.present ? data.id.value : this.id,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      size: data.size.present ? data.size.value : this.size,
      kind: data.kind.present ? data.kind.value : this.kind,
      entryCount: data.entryCount.present ? data.entryCount.value : this.entryCount,
      classCount: data.classCount.present ? data.classCount.value : this.classCount,
      minClassMajor: data.minClassMajor.present ? data.minClassMajor.value : this.minClassMajor,
      maxClassMajor: data.maxClassMajor.present ? data.maxClassMajor.value : this.maxClassMajor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveRow(')
          ..write('id: $id, ')
          ..write('sha256: $sha256, ')
          ..write('size: $size, ')
          ..write('kind: $kind, ')
          ..write('entryCount: $entryCount, ')
          ..write('classCount: $classCount, ')
          ..write('minClassMajor: $minClassMajor, ')
          ..write('maxClassMajor: $maxClassMajor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sha256, size, kind, entryCount, classCount, minClassMajor, maxClassMajor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveRow &&
          other.id == this.id &&
          other.sha256 == this.sha256 &&
          other.size == this.size &&
          other.kind == this.kind &&
          other.entryCount == this.entryCount &&
          other.classCount == this.classCount &&
          other.minClassMajor == this.minClassMajor &&
          other.maxClassMajor == this.maxClassMajor);
}

class ArchivesCompanion extends UpdateCompanion<ArchiveRow> {
  final Value<int> id;
  final Value<String> sha256;
  final Value<int> size;
  final Value<String> kind;
  final Value<int> entryCount;
  final Value<int> classCount;
  final Value<int?> minClassMajor;
  final Value<int?> maxClassMajor;
  const ArchivesCompanion({
    this.id = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.size = const Value.absent(),
    this.kind = const Value.absent(),
    this.entryCount = const Value.absent(),
    this.classCount = const Value.absent(),
    this.minClassMajor = const Value.absent(),
    this.maxClassMajor = const Value.absent(),
  });
  ArchivesCompanion.insert({
    this.id = const Value.absent(),
    required String sha256,
    required int size,
    required String kind,
    required int entryCount,
    required int classCount,
    this.minClassMajor = const Value.absent(),
    this.maxClassMajor = const Value.absent(),
  }) : sha256 = Value(sha256),
       size = Value(size),
       kind = Value(kind),
       entryCount = Value(entryCount),
       classCount = Value(classCount);
  static Insertable<ArchiveRow> custom({
    Expression<int>? id,
    Expression<String>? sha256,
    Expression<int>? size,
    Expression<String>? kind,
    Expression<int>? entryCount,
    Expression<int>? classCount,
    Expression<int>? minClassMajor,
    Expression<int>? maxClassMajor,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sha256 != null) 'sha256': sha256,
      if (size != null) 'size': size,
      if (kind != null) 'kind': kind,
      if (entryCount != null) 'entry_count': entryCount,
      if (classCount != null) 'class_count': classCount,
      if (minClassMajor != null) 'min_class_major': minClassMajor,
      if (maxClassMajor != null) 'max_class_major': maxClassMajor,
    });
  }

  ArchivesCompanion copyWith({
    Value<int>? id,
    Value<String>? sha256,
    Value<int>? size,
    Value<String>? kind,
    Value<int>? entryCount,
    Value<int>? classCount,
    Value<int?>? minClassMajor,
    Value<int?>? maxClassMajor,
  }) {
    return ArchivesCompanion(
      id: id ?? this.id,
      sha256: sha256 ?? this.sha256,
      size: size ?? this.size,
      kind: kind ?? this.kind,
      entryCount: entryCount ?? this.entryCount,
      classCount: classCount ?? this.classCount,
      minClassMajor: minClassMajor ?? this.minClassMajor,
      maxClassMajor: maxClassMajor ?? this.maxClassMajor,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (entryCount.present) {
      map['entry_count'] = Variable<int>(entryCount.value);
    }
    if (classCount.present) {
      map['class_count'] = Variable<int>(classCount.value);
    }
    if (minClassMajor.present) {
      map['min_class_major'] = Variable<int>(minClassMajor.value);
    }
    if (maxClassMajor.present) {
      map['max_class_major'] = Variable<int>(maxClassMajor.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchivesCompanion(')
          ..write('id: $id, ')
          ..write('sha256: $sha256, ')
          ..write('size: $size, ')
          ..write('kind: $kind, ')
          ..write('entryCount: $entryCount, ')
          ..write('classCount: $classCount, ')
          ..write('minClassMajor: $minClassMajor, ')
          ..write('maxClassMajor: $maxClassMajor')
          ..write(')'))
        .toString();
  }
}

class $ArchiveClassVersionsTable extends ArchiveClassVersions
    with TableInfo<$ArchiveClassVersionsTable, ArchiveClassVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchiveClassVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _archiveIdMeta = const VerificationMeta('archiveId');
  @override
  late final GeneratedColumn<int> archiveId = GeneratedColumn<int>(
    'archive_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES archives (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _majorMeta = const VerificationMeta('major');
  @override
  late final GeneratedColumn<int> major = GeneratedColumn<int>(
    'major',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [archiveId, major, count];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archive_class_versions';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveClassVersionRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('archive_id')) {
      context.handle(_archiveIdMeta, archiveId.isAcceptableOrUnknown(data['archive_id']!, _archiveIdMeta));
    } else if (isInserting) {
      context.missing(_archiveIdMeta);
    }
    if (data.containsKey('major')) {
      context.handle(_majorMeta, major.isAcceptableOrUnknown(data['major']!, _majorMeta));
    } else if (isInserting) {
      context.missing(_majorMeta);
    }
    if (data.containsKey('count')) {
      context.handle(_countMeta, count.isAcceptableOrUnknown(data['count']!, _countMeta));
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {archiveId, major};
  @override
  ArchiveClassVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveClassVersionRow(
      archiveId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}archive_id'])!,
      major: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}major'])!,
      count: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}count'])!,
    );
  }

  @override
  $ArchiveClassVersionsTable createAlias(String alias) {
    return $ArchiveClassVersionsTable(attachedDatabase, alias);
  }
}

class ArchiveClassVersionRow extends DataClass implements Insertable<ArchiveClassVersionRow> {
  final int archiveId;
  final int major;
  final int count;
  const ArchiveClassVersionRow({required this.archiveId, required this.major, required this.count});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['archive_id'] = Variable<int>(archiveId);
    map['major'] = Variable<int>(major);
    map['count'] = Variable<int>(count);
    return map;
  }

  ArchiveClassVersionsCompanion toCompanion(bool nullToAbsent) {
    return ArchiveClassVersionsCompanion(archiveId: Value(archiveId), major: Value(major), count: Value(count));
  }

  factory ArchiveClassVersionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveClassVersionRow(
      archiveId: serializer.fromJson<int>(json['archiveId']),
      major: serializer.fromJson<int>(json['major']),
      count: serializer.fromJson<int>(json['count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'archiveId': serializer.toJson<int>(archiveId),
      'major': serializer.toJson<int>(major),
      'count': serializer.toJson<int>(count),
    };
  }

  ArchiveClassVersionRow copyWith({int? archiveId, int? major, int? count}) => ArchiveClassVersionRow(
    archiveId: archiveId ?? this.archiveId,
    major: major ?? this.major,
    count: count ?? this.count,
  );
  ArchiveClassVersionRow copyWithCompanion(ArchiveClassVersionsCompanion data) {
    return ArchiveClassVersionRow(
      archiveId: data.archiveId.present ? data.archiveId.value : this.archiveId,
      major: data.major.present ? data.major.value : this.major,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveClassVersionRow(')
          ..write('archiveId: $archiveId, ')
          ..write('major: $major, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(archiveId, major, count);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveClassVersionRow &&
          other.archiveId == this.archiveId &&
          other.major == this.major &&
          other.count == this.count);
}

class ArchiveClassVersionsCompanion extends UpdateCompanion<ArchiveClassVersionRow> {
  final Value<int> archiveId;
  final Value<int> major;
  final Value<int> count;
  final Value<int> rowid;
  const ArchiveClassVersionsCompanion({
    this.archiveId = const Value.absent(),
    this.major = const Value.absent(),
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ArchiveClassVersionsCompanion.insert({
    required int archiveId,
    required int major,
    required int count,
    this.rowid = const Value.absent(),
  }) : archiveId = Value(archiveId),
       major = Value(major),
       count = Value(count);
  static Insertable<ArchiveClassVersionRow> custom({
    Expression<int>? archiveId,
    Expression<int>? major,
    Expression<int>? count,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (archiveId != null) 'archive_id': archiveId,
      if (major != null) 'major': major,
      if (count != null) 'count': count,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ArchiveClassVersionsCompanion copyWith({
    Value<int>? archiveId,
    Value<int>? major,
    Value<int>? count,
    Value<int>? rowid,
  }) {
    return ArchiveClassVersionsCompanion(
      archiveId: archiveId ?? this.archiveId,
      major: major ?? this.major,
      count: count ?? this.count,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (archiveId.present) {
      map['archive_id'] = Variable<int>(archiveId.value);
    }
    if (major.present) {
      map['major'] = Variable<int>(major.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveClassVersionsCompanion(')
          ..write('archiveId: $archiveId, ')
          ..write('major: $major, ')
          ..write('count: $count, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ArchiveLocationsTable extends ArchiveLocations with TableInfo<$ArchiveLocationsTable, ArchiveLocationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchiveLocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archiveIdMeta = const VerificationMeta('archiveId');
  @override
  late final GeneratedColumn<int> archiveId = GeneratedColumn<int>(
    'archive_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES archives (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta('parentId');
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES archive_locations (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _inputIdMeta = const VerificationMeta('inputId');
  @override
  late final GeneratedColumn<int> inputId = GeneratedColumn<int>(
    'input_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES inputs (id)'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _depthMeta = const VerificationMeta('depth');
  @override
  late final GeneratedColumn<int> depth = GeneratedColumn<int>(
    'depth',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, archiveId, parentId, inputId, path, depth];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archive_locations';
  @override
  VerificationContext validateIntegrity(Insertable<ArchiveLocationRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('archive_id')) {
      context.handle(_archiveIdMeta, archiveId.isAcceptableOrUnknown(data['archive_id']!, _archiveIdMeta));
    } else if (isInserting) {
      context.missing(_archiveIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(_parentIdMeta, parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta));
    }
    if (data.containsKey('input_id')) {
      context.handle(_inputIdMeta, inputId.isAcceptableOrUnknown(data['input_id']!, _inputIdMeta));
    } else if (isInserting) {
      context.missing(_inputIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('depth')) {
      context.handle(_depthMeta, depth.isAcceptableOrUnknown(data['depth']!, _depthMeta));
    } else if (isInserting) {
      context.missing(_depthMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ArchiveLocationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArchiveLocationRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      archiveId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}archive_id'])!,
      parentId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}parent_id']),
      inputId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}input_id'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      depth: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}depth'])!,
    );
  }

  @override
  $ArchiveLocationsTable createAlias(String alias) {
    return $ArchiveLocationsTable(attachedDatabase, alias);
  }
}

class ArchiveLocationRow extends DataClass implements Insertable<ArchiveLocationRow> {
  final int id;
  final int archiveId;
  final int? parentId;
  final int inputId;

  /// Original display path: file path, then `!/<entry name>` per nesting level.
  final String path;
  final int depth;
  const ArchiveLocationRow({
    required this.id,
    required this.archiveId,
    this.parentId,
    required this.inputId,
    required this.path,
    required this.depth,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['archive_id'] = Variable<int>(archiveId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    map['input_id'] = Variable<int>(inputId);
    map['path'] = Variable<String>(path);
    map['depth'] = Variable<int>(depth);
    return map;
  }

  ArchiveLocationsCompanion toCompanion(bool nullToAbsent) {
    return ArchiveLocationsCompanion(
      id: Value(id),
      archiveId: Value(archiveId),
      parentId: parentId == null && nullToAbsent ? const Value.absent() : Value(parentId),
      inputId: Value(inputId),
      path: Value(path),
      depth: Value(depth),
    );
  }

  factory ArchiveLocationRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArchiveLocationRow(
      id: serializer.fromJson<int>(json['id']),
      archiveId: serializer.fromJson<int>(json['archiveId']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      inputId: serializer.fromJson<int>(json['inputId']),
      path: serializer.fromJson<String>(json['path']),
      depth: serializer.fromJson<int>(json['depth']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'archiveId': serializer.toJson<int>(archiveId),
      'parentId': serializer.toJson<int?>(parentId),
      'inputId': serializer.toJson<int>(inputId),
      'path': serializer.toJson<String>(path),
      'depth': serializer.toJson<int>(depth),
    };
  }

  ArchiveLocationRow copyWith({
    int? id,
    int? archiveId,
    Value<int?> parentId = const Value.absent(),
    int? inputId,
    String? path,
    int? depth,
  }) => ArchiveLocationRow(
    id: id ?? this.id,
    archiveId: archiveId ?? this.archiveId,
    parentId: parentId.present ? parentId.value : this.parentId,
    inputId: inputId ?? this.inputId,
    path: path ?? this.path,
    depth: depth ?? this.depth,
  );
  ArchiveLocationRow copyWithCompanion(ArchiveLocationsCompanion data) {
    return ArchiveLocationRow(
      id: data.id.present ? data.id.value : this.id,
      archiveId: data.archiveId.present ? data.archiveId.value : this.archiveId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      inputId: data.inputId.present ? data.inputId.value : this.inputId,
      path: data.path.present ? data.path.value : this.path,
      depth: data.depth.present ? data.depth.value : this.depth,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveLocationRow(')
          ..write('id: $id, ')
          ..write('archiveId: $archiveId, ')
          ..write('parentId: $parentId, ')
          ..write('inputId: $inputId, ')
          ..write('path: $path, ')
          ..write('depth: $depth')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, archiveId, parentId, inputId, path, depth);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArchiveLocationRow &&
          other.id == this.id &&
          other.archiveId == this.archiveId &&
          other.parentId == this.parentId &&
          other.inputId == this.inputId &&
          other.path == this.path &&
          other.depth == this.depth);
}

class ArchiveLocationsCompanion extends UpdateCompanion<ArchiveLocationRow> {
  final Value<int> id;
  final Value<int> archiveId;
  final Value<int?> parentId;
  final Value<int> inputId;
  final Value<String> path;
  final Value<int> depth;
  const ArchiveLocationsCompanion({
    this.id = const Value.absent(),
    this.archiveId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.inputId = const Value.absent(),
    this.path = const Value.absent(),
    this.depth = const Value.absent(),
  });
  ArchiveLocationsCompanion.insert({
    this.id = const Value.absent(),
    required int archiveId,
    this.parentId = const Value.absent(),
    required int inputId,
    required String path,
    required int depth,
  }) : archiveId = Value(archiveId),
       inputId = Value(inputId),
       path = Value(path),
       depth = Value(depth);
  static Insertable<ArchiveLocationRow> custom({
    Expression<int>? id,
    Expression<int>? archiveId,
    Expression<int>? parentId,
    Expression<int>? inputId,
    Expression<String>? path,
    Expression<int>? depth,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (archiveId != null) 'archive_id': archiveId,
      if (parentId != null) 'parent_id': parentId,
      if (inputId != null) 'input_id': inputId,
      if (path != null) 'path': path,
      if (depth != null) 'depth': depth,
    });
  }

  ArchiveLocationsCompanion copyWith({
    Value<int>? id,
    Value<int>? archiveId,
    Value<int?>? parentId,
    Value<int>? inputId,
    Value<String>? path,
    Value<int>? depth,
  }) {
    return ArchiveLocationsCompanion(
      id: id ?? this.id,
      archiveId: archiveId ?? this.archiveId,
      parentId: parentId ?? this.parentId,
      inputId: inputId ?? this.inputId,
      path: path ?? this.path,
      depth: depth ?? this.depth,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (archiveId.present) {
      map['archive_id'] = Variable<int>(archiveId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (inputId.present) {
      map['input_id'] = Variable<int>(inputId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (depth.present) {
      map['depth'] = Variable<int>(depth.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchiveLocationsCompanion(')
          ..write('id: $id, ')
          ..write('archiveId: $archiveId, ')
          ..write('parentId: $parentId, ')
          ..write('inputId: $inputId, ')
          ..write('path: $path, ')
          ..write('depth: $depth')
          ..write(')'))
        .toString();
  }
}

class $LooseClassesTable extends LooseClasses with TableInfo<$LooseClassesTable, LooseClassRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LooseClassesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _inputIdMeta = const VerificationMeta('inputId');
  @override
  late final GeneratedColumn<int> inputId = GeneratedColumn<int>(
    'input_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES inputs (id)'),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _majorMeta = const VerificationMeta('major');
  @override
  late final GeneratedColumn<int> major = GeneratedColumn<int>(
    'major',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minorMeta = const VerificationMeta('minor');
  @override
  late final GeneratedColumn<int> minor = GeneratedColumn<int>(
    'minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, inputId, path, size, major, minor];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loose_classes';
  @override
  VerificationContext validateIntegrity(Insertable<LooseClassRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('input_id')) {
      context.handle(_inputIdMeta, inputId.isAcceptableOrUnknown(data['input_id']!, _inputIdMeta));
    } else if (isInserting) {
      context.missing(_inputIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('size')) {
      context.handle(_sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('major')) {
      context.handle(_majorMeta, major.isAcceptableOrUnknown(data['major']!, _majorMeta));
    } else if (isInserting) {
      context.missing(_majorMeta);
    }
    if (data.containsKey('minor')) {
      context.handle(_minorMeta, minor.isAcceptableOrUnknown(data['minor']!, _minorMeta));
    } else if (isInserting) {
      context.missing(_minorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LooseClassRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LooseClassRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      inputId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}input_id'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      size: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      major: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}major'])!,
      minor: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}minor'])!,
    );
  }

  @override
  $LooseClassesTable createAlias(String alias) {
    return $LooseClassesTable(attachedDatabase, alias);
  }
}

class LooseClassRow extends DataClass implements Insertable<LooseClassRow> {
  final int id;
  final int inputId;
  final String path;
  final int size;
  final int major;
  final int minor;
  const LooseClassRow({
    required this.id,
    required this.inputId,
    required this.path,
    required this.size,
    required this.major,
    required this.minor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['input_id'] = Variable<int>(inputId);
    map['path'] = Variable<String>(path);
    map['size'] = Variable<int>(size);
    map['major'] = Variable<int>(major);
    map['minor'] = Variable<int>(minor);
    return map;
  }

  LooseClassesCompanion toCompanion(bool nullToAbsent) {
    return LooseClassesCompanion(
      id: Value(id),
      inputId: Value(inputId),
      path: Value(path),
      size: Value(size),
      major: Value(major),
      minor: Value(minor),
    );
  }

  factory LooseClassRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LooseClassRow(
      id: serializer.fromJson<int>(json['id']),
      inputId: serializer.fromJson<int>(json['inputId']),
      path: serializer.fromJson<String>(json['path']),
      size: serializer.fromJson<int>(json['size']),
      major: serializer.fromJson<int>(json['major']),
      minor: serializer.fromJson<int>(json['minor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'inputId': serializer.toJson<int>(inputId),
      'path': serializer.toJson<String>(path),
      'size': serializer.toJson<int>(size),
      'major': serializer.toJson<int>(major),
      'minor': serializer.toJson<int>(minor),
    };
  }

  LooseClassRow copyWith({int? id, int? inputId, String? path, int? size, int? major, int? minor}) => LooseClassRow(
    id: id ?? this.id,
    inputId: inputId ?? this.inputId,
    path: path ?? this.path,
    size: size ?? this.size,
    major: major ?? this.major,
    minor: minor ?? this.minor,
  );
  LooseClassRow copyWithCompanion(LooseClassesCompanion data) {
    return LooseClassRow(
      id: data.id.present ? data.id.value : this.id,
      inputId: data.inputId.present ? data.inputId.value : this.inputId,
      path: data.path.present ? data.path.value : this.path,
      size: data.size.present ? data.size.value : this.size,
      major: data.major.present ? data.major.value : this.major,
      minor: data.minor.present ? data.minor.value : this.minor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LooseClassRow(')
          ..write('id: $id, ')
          ..write('inputId: $inputId, ')
          ..write('path: $path, ')
          ..write('size: $size, ')
          ..write('major: $major, ')
          ..write('minor: $minor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, inputId, path, size, major, minor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LooseClassRow &&
          other.id == this.id &&
          other.inputId == this.inputId &&
          other.path == this.path &&
          other.size == this.size &&
          other.major == this.major &&
          other.minor == this.minor);
}

class LooseClassesCompanion extends UpdateCompanion<LooseClassRow> {
  final Value<int> id;
  final Value<int> inputId;
  final Value<String> path;
  final Value<int> size;
  final Value<int> major;
  final Value<int> minor;
  const LooseClassesCompanion({
    this.id = const Value.absent(),
    this.inputId = const Value.absent(),
    this.path = const Value.absent(),
    this.size = const Value.absent(),
    this.major = const Value.absent(),
    this.minor = const Value.absent(),
  });
  LooseClassesCompanion.insert({
    this.id = const Value.absent(),
    required int inputId,
    required String path,
    required int size,
    required int major,
    required int minor,
  }) : inputId = Value(inputId),
       path = Value(path),
       size = Value(size),
       major = Value(major),
       minor = Value(minor);
  static Insertable<LooseClassRow> custom({
    Expression<int>? id,
    Expression<int>? inputId,
    Expression<String>? path,
    Expression<int>? size,
    Expression<int>? major,
    Expression<int>? minor,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (inputId != null) 'input_id': inputId,
      if (path != null) 'path': path,
      if (size != null) 'size': size,
      if (major != null) 'major': major,
      if (minor != null) 'minor': minor,
    });
  }

  LooseClassesCompanion copyWith({
    Value<int>? id,
    Value<int>? inputId,
    Value<String>? path,
    Value<int>? size,
    Value<int>? major,
    Value<int>? minor,
  }) {
    return LooseClassesCompanion(
      id: id ?? this.id,
      inputId: inputId ?? this.inputId,
      path: path ?? this.path,
      size: size ?? this.size,
      major: major ?? this.major,
      minor: minor ?? this.minor,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (inputId.present) {
      map['input_id'] = Variable<int>(inputId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (major.present) {
      map['major'] = Variable<int>(major.value);
    }
    if (minor.present) {
      map['minor'] = Variable<int>(minor.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LooseClassesCompanion(')
          ..write('id: $id, ')
          ..write('inputId: $inputId, ')
          ..write('path: $path, ')
          ..write('size: $size, ')
          ..write('major: $major, ')
          ..write('minor: $minor')
          ..write(')'))
        .toString();
  }
}

class $FindingsTable extends Findings with TableInfo<$FindingsTable, FindingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FindingsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, source, kind, path, detail, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'findings';
  @override
  VerificationContext validateIntegrity(Insertable<FindingRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(_detailMeta, detail.isAcceptableOrUnknown(data['detail']!, _detailMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FindingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FindingRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      detail: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}detail']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $FindingsTable createAlias(String alias) {
    return $FindingsTable(attachedDatabase, alias);
  }
}

class FindingRow extends DataClass implements Insertable<FindingRow> {
  final int id;

  /// Job that produced it (`scan`, later `decompile`, …); a rerun replaces its own findings.
  final String source;

  /// Problem type (e.g. `archiveCorrupt`).
  final String kind;
  final String path;
  final String? detail;
  final DateTime createdAt;
  const FindingRow({
    required this.id,
    required this.source,
    required this.kind,
    required this.path,
    this.detail,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source'] = Variable<String>(source);
    map['kind'] = Variable<String>(kind);
    map['path'] = Variable<String>(path);
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FindingsCompanion toCompanion(bool nullToAbsent) {
    return FindingsCompanion(
      id: Value(id),
      source: Value(source),
      kind: Value(kind),
      path: Value(path),
      detail: detail == null && nullToAbsent ? const Value.absent() : Value(detail),
      createdAt: Value(createdAt),
    );
  }

  factory FindingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FindingRow(
      id: serializer.fromJson<int>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      kind: serializer.fromJson<String>(json['kind']),
      path: serializer.fromJson<String>(json['path']),
      detail: serializer.fromJson<String?>(json['detail']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(source),
      'kind': serializer.toJson<String>(kind),
      'path': serializer.toJson<String>(path),
      'detail': serializer.toJson<String?>(detail),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FindingRow copyWith({
    int? id,
    String? source,
    String? kind,
    String? path,
    Value<String?> detail = const Value.absent(),
    DateTime? createdAt,
  }) => FindingRow(
    id: id ?? this.id,
    source: source ?? this.source,
    kind: kind ?? this.kind,
    path: path ?? this.path,
    detail: detail.present ? detail.value : this.detail,
    createdAt: createdAt ?? this.createdAt,
  );
  FindingRow copyWithCompanion(FindingsCompanion data) {
    return FindingRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      kind: data.kind.present ? data.kind.value : this.kind,
      path: data.path.present ? data.path.value : this.path,
      detail: data.detail.present ? data.detail.value : this.detail,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FindingRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('detail: $detail, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, source, kind, path, detail, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FindingRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.kind == this.kind &&
          other.path == this.path &&
          other.detail == this.detail &&
          other.createdAt == this.createdAt);
}

class FindingsCompanion extends UpdateCompanion<FindingRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<String> kind;
  final Value<String> path;
  final Value<String?> detail;
  final Value<DateTime> createdAt;
  const FindingsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.kind = const Value.absent(),
    this.path = const Value.absent(),
    this.detail = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FindingsCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required String kind,
    required String path,
    this.detail = const Value.absent(),
    required DateTime createdAt,
  }) : source = Value(source),
       kind = Value(kind),
       path = Value(path),
       createdAt = Value(createdAt);
  static Insertable<FindingRow> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<String>? kind,
    Expression<String>? path,
    Expression<String>? detail,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (kind != null) 'kind': kind,
      if (path != null) 'path': path,
      if (detail != null) 'detail': detail,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FindingsCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<String>? kind,
    Value<String>? path,
    Value<String?>? detail,
    Value<DateTime>? createdAt,
  }) {
    return FindingsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      kind: kind ?? this.kind,
      path: path ?? this.path,
      detail: detail ?? this.detail,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FindingsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('detail: $detail, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$WorkspaceDatabase extends GeneratedDatabase {
  _$WorkspaceDatabase(QueryExecutor e) : super(e);
  $WorkspaceDatabaseManager get managers => $WorkspaceDatabaseManager(this);
  late final $WorkspaceMetaTable workspaceMeta = $WorkspaceMetaTable(this);
  late final $InputsTable inputs = $InputsTable(this);
  late final $ArchivesTable archives = $ArchivesTable(this);
  late final $ArchiveClassVersionsTable archiveClassVersions = $ArchiveClassVersionsTable(this);
  late final $ArchiveLocationsTable archiveLocations = $ArchiveLocationsTable(this);
  late final $LooseClassesTable looseClasses = $LooseClassesTable(this);
  late final $FindingsTable findings = $FindingsTable(this);
  late final Index archiveLocationsArchiveId = Index(
    'archive_locations_archive_id',
    'CREATE INDEX archive_locations_archive_id ON archive_locations (archive_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    workspaceMeta,
    inputs,
    archives,
    archiveClassVersions,
    archiveLocations,
    looseClasses,
    findings,
    archiveLocationsArchiveId,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('archives', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('archive_class_versions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('archives', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('archive_locations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('archive_locations', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('archive_locations', kind: UpdateKind.delete)],
    ),
  ]);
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

final class $$InputsTableReferences extends BaseReferences<_$WorkspaceDatabase, $InputsTable, InputRow> {
  $$InputsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ArchiveLocationsTable, List<ArchiveLocationRow>> _archiveLocationsRefsTable(
    _$WorkspaceDatabase db,
  ) => MultiTypedResultKey.fromTable(db.archiveLocations, aliasName: 'inputs__id__archive_locations__input_id');

  $$ArchiveLocationsTableProcessedTableManager get archiveLocationsRefs {
    final manager = $$ArchiveLocationsTableTableManager(
      $_db,
      $_db.archiveLocations,
    ).filter((f) => f.inputId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_archiveLocationsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LooseClassesTable, List<LooseClassRow>> _looseClassesRefsTable(_$WorkspaceDatabase db) =>
      MultiTypedResultKey.fromTable(db.looseClasses, aliasName: 'inputs__id__loose_classes__input_id');

  $$LooseClassesTableProcessedTableManager get looseClassesRefs {
    final manager = $$LooseClassesTableTableManager(
      $_db,
      $_db.looseClasses,
    ).filter((f) => f.inputId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_looseClassesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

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

  Expression<bool> archiveLocationsRefs(Expression<bool> Function($$ArchiveLocationsTableFilterComposer f) f) {
    final $$ArchiveLocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.inputId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableFilterComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> looseClassesRefs(Expression<bool> Function($$LooseClassesTableFilterComposer f) f) {
    final $$LooseClassesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.looseClasses,
      getReferencedColumn: (t) => t.inputId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LooseClassesTableFilterComposer(
            $db: $db,
            $table: $db.looseClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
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

  Expression<T> archiveLocationsRefs<T extends Object>(
    Expression<T> Function($$ArchiveLocationsTableAnnotationComposer a) f,
  ) {
    final $$ArchiveLocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.inputId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> looseClassesRefs<T extends Object>(Expression<T> Function($$LooseClassesTableAnnotationComposer a) f) {
    final $$LooseClassesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.looseClasses,
      getReferencedColumn: (t) => t.inputId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LooseClassesTableAnnotationComposer(
            $db: $db,
            $table: $db.looseClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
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
          (InputRow, $$InputsTableReferences),
          InputRow,
          PrefetchHooks Function({bool archiveLocationsRefs, bool looseClassesRefs})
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
              .map((e) => (e.readTable<$InputsTable, InputRow>(table), $$InputsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({archiveLocationsRefs = false, looseClassesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (archiveLocationsRefs) db.archiveLocations,
                if (looseClassesRefs) db.looseClasses,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (archiveLocationsRefs)
                    await $_getPrefetchedDataByColumns<
                      InputRow,
                      $InputsTable,
                      ArchiveLocationRow,
                      $ArchiveLocationsTable
                    >(
                      currentTable: table,
                      referencedTable: $$InputsTableReferences._archiveLocationsRefsTable(db),
                      managerFromTypedResult: (p0) => $$InputsTableReferences(db, table, p0).archiveLocationsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'input_id',
                      typedResults: items,
                    ),
                  if (looseClassesRefs)
                    await $_getPrefetchedDataByColumns<InputRow, $InputsTable, LooseClassRow, $LooseClassesTable>(
                      currentTable: table,
                      referencedTable: $$InputsTableReferences._looseClassesRefsTable(db),
                      managerFromTypedResult: (p0) => $$InputsTableReferences(db, table, p0).looseClassesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'input_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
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
      (InputRow, $$InputsTableReferences),
      InputRow,
      PrefetchHooks Function({bool archiveLocationsRefs, bool looseClassesRefs})
    >;
typedef $$ArchivesTableCreateCompanionBuilder = ArchivesCompanion Function({
  Value<int> id,
  required String sha256,
  required int size,
  required String kind,
  required int entryCount,
  required int classCount,
  Value<int?> minClassMajor,
  Value<int?> maxClassMajor,
});
typedef $$ArchivesTableUpdateCompanionBuilder = ArchivesCompanion Function({
  Value<int> id,
  Value<String> sha256,
  Value<int> size,
  Value<String> kind,
  Value<int> entryCount,
  Value<int> classCount,
  Value<int?> minClassMajor,
  Value<int?> maxClassMajor,
});

final class $$ArchivesTableReferences extends BaseReferences<_$WorkspaceDatabase, $ArchivesTable, ArchiveRow> {
  $$ArchivesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ArchiveClassVersionsTable, List<ArchiveClassVersionRow>> _archiveClassVersionsRefsTable(
    _$WorkspaceDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.archiveClassVersions,
    aliasName: 'archives__id__archive_class_versions__archive_id',
  );

  $$ArchiveClassVersionsTableProcessedTableManager get archiveClassVersionsRefs {
    final manager = $$ArchiveClassVersionsTableTableManager(
      $_db,
      $_db.archiveClassVersions,
    ).filter((f) => f.archiveId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_archiveClassVersionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ArchiveLocationsTable, List<ArchiveLocationRow>> _archiveLocationsRefsTable(
    _$WorkspaceDatabase db,
  ) => MultiTypedResultKey.fromTable(db.archiveLocations, aliasName: 'archives__id__archive_locations__archive_id');

  $$ArchiveLocationsTableProcessedTableManager get archiveLocationsRefs {
    final manager = $$ArchiveLocationsTableTableManager(
      $_db,
      $_db.archiveLocations,
    ).filter((f) => f.archiveId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_archiveLocationsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ArchivesTableFilterComposer extends Composer<_$WorkspaceDatabase, $ArchivesTable> {
  $$ArchivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size => $composableBuilder(column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get entryCount =>
      $composableBuilder(column: $table.entryCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minClassMajor =>
      $composableBuilder(column: $table.minClassMajor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get maxClassMajor =>
      $composableBuilder(column: $table.maxClassMajor, builder: (column) => ColumnFilters(column));

  Expression<bool> archiveClassVersionsRefs(Expression<bool> Function($$ArchiveClassVersionsTableFilterComposer f) f) {
    final $$ArchiveClassVersionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveClassVersions,
      getReferencedColumn: (t) => t.archiveId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveClassVersionsTableFilterComposer(
            $db: $db,
            $table: $db.archiveClassVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> archiveLocationsRefs(Expression<bool> Function($$ArchiveLocationsTableFilterComposer f) f) {
    final $$ArchiveLocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.archiveId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableFilterComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArchivesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $ArchivesTable> {
  $$ArchivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get entryCount =>
      $composableBuilder(column: $table.entryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minClassMajor =>
      $composableBuilder(column: $table.minClassMajor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get maxClassMajor =>
      $composableBuilder(column: $table.maxClassMajor, builder: (column) => ColumnOrderings(column));
}

class $$ArchivesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $ArchivesTable> {
  $$ArchivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sha256 => $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get size => $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get entryCount => $composableBuilder(column: $table.entryCount, builder: (column) => column);

  GeneratedColumn<int> get classCount => $composableBuilder(column: $table.classCount, builder: (column) => column);

  GeneratedColumn<int> get minClassMajor =>
      $composableBuilder(column: $table.minClassMajor, builder: (column) => column);

  GeneratedColumn<int> get maxClassMajor =>
      $composableBuilder(column: $table.maxClassMajor, builder: (column) => column);

  Expression<T> archiveClassVersionsRefs<T extends Object>(
    Expression<T> Function($$ArchiveClassVersionsTableAnnotationComposer a) f,
  ) {
    final $$ArchiveClassVersionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveClassVersions,
      getReferencedColumn: (t) => t.archiveId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveClassVersionsTableAnnotationComposer(
            $db: $db,
            $table: $db.archiveClassVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> archiveLocationsRefs<T extends Object>(
    Expression<T> Function($$ArchiveLocationsTableAnnotationComposer a) f,
  ) {
    final $$ArchiveLocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.archiveId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ArchivesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $ArchivesTable,
          ArchiveRow,
          $$ArchivesTableFilterComposer,
          $$ArchivesTableOrderingComposer,
          $$ArchivesTableAnnotationComposer,
          $$ArchivesTableCreateCompanionBuilder,
          $$ArchivesTableUpdateCompanionBuilder,
          (ArchiveRow, $$ArchivesTableReferences),
          ArchiveRow,
          PrefetchHooks Function({bool archiveClassVersionsRefs, bool archiveLocationsRefs})
        > {
  $$ArchivesTableTableManager(_$WorkspaceDatabase db, $ArchivesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ArchivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ArchivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ArchivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> entryCount = const Value.absent(),
                Value<int> classCount = const Value.absent(),
                Value<int?> minClassMajor = const Value.absent(),
                Value<int?> maxClassMajor = const Value.absent(),
              }) => ArchivesCompanion(
                id: id,
                sha256: sha256,
                size: size,
                kind: kind,
                entryCount: entryCount,
                classCount: classCount,
                minClassMajor: minClassMajor,
                maxClassMajor: maxClassMajor,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sha256,
                required int size,
                required String kind,
                required int entryCount,
                required int classCount,
                Value<int?> minClassMajor = const Value.absent(),
                Value<int?> maxClassMajor = const Value.absent(),
              }) => ArchivesCompanion.insert(
                id: id,
                sha256: sha256,
                size: size,
                kind: kind,
                entryCount: entryCount,
                classCount: classCount,
                minClassMajor: minClassMajor,
                maxClassMajor: maxClassMajor,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$ArchivesTable, ArchiveRow>(table), $$ArchivesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({archiveClassVersionsRefs = false, archiveLocationsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (archiveClassVersionsRefs) db.archiveClassVersions,
                if (archiveLocationsRefs) db.archiveLocations,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (archiveClassVersionsRefs)
                    await $_getPrefetchedDataByColumns<
                      ArchiveRow,
                      $ArchivesTable,
                      ArchiveClassVersionRow,
                      $ArchiveClassVersionsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ArchivesTableReferences._archiveClassVersionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$ArchivesTableReferences(db, table, p0).archiveClassVersionsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'archive_id',
                      typedResults: items,
                    ),
                  if (archiveLocationsRefs)
                    await $_getPrefetchedDataByColumns<
                      ArchiveRow,
                      $ArchivesTable,
                      ArchiveLocationRow,
                      $ArchiveLocationsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ArchivesTableReferences._archiveLocationsRefsTable(db),
                      managerFromTypedResult: (p0) => $$ArchivesTableReferences(db, table, p0).archiveLocationsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'archive_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ArchivesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $ArchivesTable,
      ArchiveRow,
      $$ArchivesTableFilterComposer,
      $$ArchivesTableOrderingComposer,
      $$ArchivesTableAnnotationComposer,
      $$ArchivesTableCreateCompanionBuilder,
      $$ArchivesTableUpdateCompanionBuilder,
      (ArchiveRow, $$ArchivesTableReferences),
      ArchiveRow,
      PrefetchHooks Function({bool archiveClassVersionsRefs, bool archiveLocationsRefs})
    >;
typedef $$ArchiveClassVersionsTableCreateCompanionBuilder = ArchiveClassVersionsCompanion Function({
  required int archiveId,
  required int major,
  required int count,
  Value<int> rowid,
});
typedef $$ArchiveClassVersionsTableUpdateCompanionBuilder = ArchiveClassVersionsCompanion Function({
  Value<int> archiveId,
  Value<int> major,
  Value<int> count,
  Value<int> rowid,
});

final class $$ArchiveClassVersionsTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $ArchiveClassVersionsTable, ArchiveClassVersionRow> {
  $$ArchiveClassVersionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ArchivesTable _archiveIdTable(_$WorkspaceDatabase db) =>
      db.archives.createAlias('archive_class_versions__archive_id__archives__id');

  $$ArchivesTableProcessedTableManager get archiveId {
    final $_column = $_itemColumn<int>('archive_id')!;

    final manager = $$ArchivesTableTableManager($_db, $_db.archives).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_archiveIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ArchiveClassVersionsTableFilterComposer extends Composer<_$WorkspaceDatabase, $ArchiveClassVersionsTable> {
  $$ArchiveClassVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get major => $composableBuilder(column: $table.major, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get count => $composableBuilder(column: $table.count, builder: (column) => ColumnFilters(column));

  $$ArchivesTableFilterComposer get archiveId {
    final $$ArchivesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableFilterComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveClassVersionsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $ArchiveClassVersionsTable> {
  $$ArchiveClassVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get major =>
      $composableBuilder(column: $table.major, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => ColumnOrderings(column));

  $$ArchivesTableOrderingComposer get archiveId {
    final $$ArchivesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableOrderingComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveClassVersionsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $ArchiveClassVersionsTable> {
  $$ArchiveClassVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get major => $composableBuilder(column: $table.major, builder: (column) => column);

  GeneratedColumn<int> get count => $composableBuilder(column: $table.count, builder: (column) => column);

  $$ArchivesTableAnnotationComposer get archiveId {
    final $$ArchivesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableAnnotationComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveClassVersionsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $ArchiveClassVersionsTable,
          ArchiveClassVersionRow,
          $$ArchiveClassVersionsTableFilterComposer,
          $$ArchiveClassVersionsTableOrderingComposer,
          $$ArchiveClassVersionsTableAnnotationComposer,
          $$ArchiveClassVersionsTableCreateCompanionBuilder,
          $$ArchiveClassVersionsTableUpdateCompanionBuilder,
          (ArchiveClassVersionRow, $$ArchiveClassVersionsTableReferences),
          ArchiveClassVersionRow,
          PrefetchHooks Function({bool archiveId})
        > {
  $$ArchiveClassVersionsTableTableManager(_$WorkspaceDatabase db, $ArchiveClassVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ArchiveClassVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ArchiveClassVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ArchiveClassVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> archiveId = const Value.absent(),
            Value<int> major = const Value.absent(),
            Value<int> count = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ArchiveClassVersionsCompanion(archiveId: archiveId, major: major, count: count, rowid: rowid),
          createCompanionCallback: ({
            required int archiveId,
            required int major,
            required int count,
            Value<int> rowid = const Value.absent(),
          }) => ArchiveClassVersionsCompanion.insert(archiveId: archiveId, major: major, count: count, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArchiveClassVersionsTable, ArchiveClassVersionRow>(table),
                  $$ArchiveClassVersionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({archiveId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (archiveId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.archiveId,
                        referencedTable: $$ArchiveClassVersionsTableReferences._archiveIdTable(db),
                        referencedColumn: $$ArchiveClassVersionsTableReferences._archiveIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ArchiveClassVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $ArchiveClassVersionsTable,
      ArchiveClassVersionRow,
      $$ArchiveClassVersionsTableFilterComposer,
      $$ArchiveClassVersionsTableOrderingComposer,
      $$ArchiveClassVersionsTableAnnotationComposer,
      $$ArchiveClassVersionsTableCreateCompanionBuilder,
      $$ArchiveClassVersionsTableUpdateCompanionBuilder,
      (ArchiveClassVersionRow, $$ArchiveClassVersionsTableReferences),
      ArchiveClassVersionRow,
      PrefetchHooks Function({bool archiveId})
    >;
typedef $$ArchiveLocationsTableCreateCompanionBuilder = ArchiveLocationsCompanion Function({
  Value<int> id,
  required int archiveId,
  Value<int?> parentId,
  required int inputId,
  required String path,
  required int depth,
});
typedef $$ArchiveLocationsTableUpdateCompanionBuilder = ArchiveLocationsCompanion Function({
  Value<int> id,
  Value<int> archiveId,
  Value<int?> parentId,
  Value<int> inputId,
  Value<String> path,
  Value<int> depth,
});

final class $$ArchiveLocationsTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $ArchiveLocationsTable, ArchiveLocationRow> {
  $$ArchiveLocationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ArchivesTable _archiveIdTable(_$WorkspaceDatabase db) =>
      db.archives.createAlias('archive_locations__archive_id__archives__id');

  $$ArchivesTableProcessedTableManager get archiveId {
    final $_column = $_itemColumn<int>('archive_id')!;

    final manager = $$ArchivesTableTableManager($_db, $_db.archives).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_archiveIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ArchiveLocationsTable _parentIdTable(_$WorkspaceDatabase db) =>
      db.archiveLocations.createAlias('archive_locations__parent_id__archive_locations__id');

  $$ArchiveLocationsTableProcessedTableManager? get parentId {
    final $_column = $_itemColumn<int>('parent_id');
    if ($_column == null) return null;
    final manager = $$ArchiveLocationsTableTableManager(
      $_db,
      $_db.archiveLocations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $InputsTable _inputIdTable(_$WorkspaceDatabase db) =>
      db.inputs.createAlias('archive_locations__input_id__inputs__id');

  $$InputsTableProcessedTableManager get inputId {
    final $_column = $_itemColumn<int>('input_id')!;

    final manager = $$InputsTableTableManager($_db, $_db.inputs).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_inputIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ArchiveLocationsTableFilterComposer extends Composer<_$WorkspaceDatabase, $ArchiveLocationsTable> {
  $$ArchiveLocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get depth => $composableBuilder(column: $table.depth, builder: (column) => ColumnFilters(column));

  $$ArchivesTableFilterComposer get archiveId {
    final $$ArchivesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableFilterComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArchiveLocationsTableFilterComposer get parentId {
    final $$ArchiveLocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableFilterComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InputsTableFilterComposer get inputId {
    final $$InputsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableFilterComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveLocationsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $ArchiveLocationsTable> {
  $$ArchiveLocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get depth =>
      $composableBuilder(column: $table.depth, builder: (column) => ColumnOrderings(column));

  $$ArchivesTableOrderingComposer get archiveId {
    final $$ArchivesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableOrderingComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArchiveLocationsTableOrderingComposer get parentId {
    final $$ArchiveLocationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableOrderingComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InputsTableOrderingComposer get inputId {
    final $$InputsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableOrderingComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveLocationsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $ArchiveLocationsTable> {
  $$ArchiveLocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get depth => $composableBuilder(column: $table.depth, builder: (column) => column);

  $$ArchivesTableAnnotationComposer get archiveId {
    final $$ArchivesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveId,
      referencedTable: $db.archives,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchivesTableAnnotationComposer(
            $db: $db,
            $table: $db.archives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ArchiveLocationsTableAnnotationComposer get parentId {
    final $$ArchiveLocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.archiveLocations,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ArchiveLocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.archiveLocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InputsTableAnnotationComposer get inputId {
    final $$InputsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableAnnotationComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ArchiveLocationsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $ArchiveLocationsTable,
          ArchiveLocationRow,
          $$ArchiveLocationsTableFilterComposer,
          $$ArchiveLocationsTableOrderingComposer,
          $$ArchiveLocationsTableAnnotationComposer,
          $$ArchiveLocationsTableCreateCompanionBuilder,
          $$ArchiveLocationsTableUpdateCompanionBuilder,
          (ArchiveLocationRow, $$ArchiveLocationsTableReferences),
          ArchiveLocationRow,
          PrefetchHooks Function({bool archiveId, bool parentId, bool inputId})
        > {
  $$ArchiveLocationsTableTableManager(_$WorkspaceDatabase db, $ArchiveLocationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ArchiveLocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ArchiveLocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ArchiveLocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> archiveId = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<int> inputId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<int> depth = const Value.absent(),
              }) => ArchiveLocationsCompanion(
                id: id,
                archiveId: archiveId,
                parentId: parentId,
                inputId: inputId,
                path: path,
                depth: depth,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int archiveId,
                Value<int?> parentId = const Value.absent(),
                required int inputId,
                required String path,
                required int depth,
              }) => ArchiveLocationsCompanion.insert(
                id: id,
                archiveId: archiveId,
                parentId: parentId,
                inputId: inputId,
                path: path,
                depth: depth,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArchiveLocationsTable, ArchiveLocationRow>(table),
                  $$ArchiveLocationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({archiveId = false, parentId = false, inputId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (archiveId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.archiveId,
                        referencedTable: $$ArchiveLocationsTableReferences._archiveIdTable(db),
                        referencedColumn: $$ArchiveLocationsTableReferences._archiveIdTable(db).id,
                      ) as T;
                    }
                    if (parentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.parentId,
                        referencedTable: $$ArchiveLocationsTableReferences._parentIdTable(db),
                        referencedColumn: $$ArchiveLocationsTableReferences._parentIdTable(db).id,
                      ) as T;
                    }
                    if (inputId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.inputId,
                        referencedTable: $$ArchiveLocationsTableReferences._inputIdTable(db),
                        referencedColumn: $$ArchiveLocationsTableReferences._inputIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ArchiveLocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $ArchiveLocationsTable,
      ArchiveLocationRow,
      $$ArchiveLocationsTableFilterComposer,
      $$ArchiveLocationsTableOrderingComposer,
      $$ArchiveLocationsTableAnnotationComposer,
      $$ArchiveLocationsTableCreateCompanionBuilder,
      $$ArchiveLocationsTableUpdateCompanionBuilder,
      (ArchiveLocationRow, $$ArchiveLocationsTableReferences),
      ArchiveLocationRow,
      PrefetchHooks Function({bool archiveId, bool parentId, bool inputId})
    >;
typedef $$LooseClassesTableCreateCompanionBuilder = LooseClassesCompanion Function({
  Value<int> id,
  required int inputId,
  required String path,
  required int size,
  required int major,
  required int minor,
});
typedef $$LooseClassesTableUpdateCompanionBuilder = LooseClassesCompanion Function({
  Value<int> id,
  Value<int> inputId,
  Value<String> path,
  Value<int> size,
  Value<int> major,
  Value<int> minor,
});

final class $$LooseClassesTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $LooseClassesTable, LooseClassRow> {
  $$LooseClassesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $InputsTable _inputIdTable(_$WorkspaceDatabase db) =>
      db.inputs.createAlias('loose_classes__input_id__inputs__id');

  $$InputsTableProcessedTableManager get inputId {
    final $_column = $_itemColumn<int>('input_id')!;

    final manager = $$InputsTableTableManager($_db, $_db.inputs).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_inputIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LooseClassesTableFilterComposer extends Composer<_$WorkspaceDatabase, $LooseClassesTable> {
  $$LooseClassesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size => $composableBuilder(column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get major => $composableBuilder(column: $table.major, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minor => $composableBuilder(column: $table.minor, builder: (column) => ColumnFilters(column));

  $$InputsTableFilterComposer get inputId {
    final $$InputsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableFilterComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LooseClassesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $LooseClassesTable> {
  $$LooseClassesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get major =>
      $composableBuilder(column: $table.major, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minor =>
      $composableBuilder(column: $table.minor, builder: (column) => ColumnOrderings(column));

  $$InputsTableOrderingComposer get inputId {
    final $$InputsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableOrderingComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LooseClassesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $LooseClassesTable> {
  $$LooseClassesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get size => $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<int> get major => $composableBuilder(column: $table.major, builder: (column) => column);

  GeneratedColumn<int> get minor => $composableBuilder(column: $table.minor, builder: (column) => column);

  $$InputsTableAnnotationComposer get inputId {
    final $$InputsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inputId,
      referencedTable: $db.inputs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$InputsTableAnnotationComposer(
            $db: $db,
            $table: $db.inputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LooseClassesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $LooseClassesTable,
          LooseClassRow,
          $$LooseClassesTableFilterComposer,
          $$LooseClassesTableOrderingComposer,
          $$LooseClassesTableAnnotationComposer,
          $$LooseClassesTableCreateCompanionBuilder,
          $$LooseClassesTableUpdateCompanionBuilder,
          (LooseClassRow, $$LooseClassesTableReferences),
          LooseClassRow,
          PrefetchHooks Function({bool inputId})
        > {
  $$LooseClassesTableTableManager(_$WorkspaceDatabase db, $LooseClassesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LooseClassesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LooseClassesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LooseClassesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> inputId = const Value.absent(),
            Value<String> path = const Value.absent(),
            Value<int> size = const Value.absent(),
            Value<int> major = const Value.absent(),
            Value<int> minor = const Value.absent(),
          }) => LooseClassesCompanion(id: id, inputId: inputId, path: path, size: size, major: major, minor: minor),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int inputId,
                required String path,
                required int size,
                required int major,
                required int minor,
              }) => LooseClassesCompanion.insert(
                id: id,
                inputId: inputId,
                path: path,
                size: size,
                major: major,
                minor: minor,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LooseClassesTable, LooseClassRow>(table),
                  $$LooseClassesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({inputId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (inputId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.inputId,
                        referencedTable: $$LooseClassesTableReferences._inputIdTable(db),
                        referencedColumn: $$LooseClassesTableReferences._inputIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LooseClassesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $LooseClassesTable,
      LooseClassRow,
      $$LooseClassesTableFilterComposer,
      $$LooseClassesTableOrderingComposer,
      $$LooseClassesTableAnnotationComposer,
      $$LooseClassesTableCreateCompanionBuilder,
      $$LooseClassesTableUpdateCompanionBuilder,
      (LooseClassRow, $$LooseClassesTableReferences),
      LooseClassRow,
      PrefetchHooks Function({bool inputId})
    >;
typedef $$FindingsTableCreateCompanionBuilder = FindingsCompanion Function({
  Value<int> id,
  required String source,
  required String kind,
  required String path,
  Value<String?> detail,
  required DateTime createdAt,
});
typedef $$FindingsTableUpdateCompanionBuilder = FindingsCompanion Function({
  Value<int> id,
  Value<String> source,
  Value<String> kind,
  Value<String> path,
  Value<String?> detail,
  Value<DateTime> createdAt,
});

class $$FindingsTableFilterComposer extends Composer<_$WorkspaceDatabase, $FindingsTable> {
  $$FindingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$FindingsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $FindingsTable> {
  $$FindingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$FindingsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $FindingsTable> {
  $$FindingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get detail => $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$FindingsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $FindingsTable,
          FindingRow,
          $$FindingsTableFilterComposer,
          $$FindingsTableOrderingComposer,
          $$FindingsTableAnnotationComposer,
          $$FindingsTableCreateCompanionBuilder,
          $$FindingsTableUpdateCompanionBuilder,
          (FindingRow, BaseReferences<_$WorkspaceDatabase, $FindingsTable, FindingRow>),
          FindingRow,
          PrefetchHooks Function()
        > {
  $$FindingsTableTableManager(_$WorkspaceDatabase db, $FindingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FindingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FindingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FindingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> path = const Value.absent(),
            Value<String?> detail = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) => FindingsCompanion(id: id, source: source, kind: kind, path: path, detail: detail, createdAt: createdAt),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required String kind,
                required String path,
                Value<String?> detail = const Value.absent(),
                required DateTime createdAt,
              }) => FindingsCompanion.insert(
                id: id,
                source: source,
                kind: kind,
                path: path,
                detail: detail,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FindingsTable, FindingRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $FindingsTable, FindingRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FindingsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $FindingsTable,
      FindingRow,
      $$FindingsTableFilterComposer,
      $$FindingsTableOrderingComposer,
      $$FindingsTableAnnotationComposer,
      $$FindingsTableCreateCompanionBuilder,
      $$FindingsTableUpdateCompanionBuilder,
      (FindingRow, BaseReferences<_$WorkspaceDatabase, $FindingsTable, FindingRow>),
      FindingRow,
      PrefetchHooks Function()
    >;

class $WorkspaceDatabaseManager {
  final _$WorkspaceDatabase _db;
  $WorkspaceDatabaseManager(this._db);
  $$WorkspaceMetaTableTableManager get workspaceMeta => $$WorkspaceMetaTableTableManager(_db, _db.workspaceMeta);
  $$InputsTableTableManager get inputs => $$InputsTableTableManager(_db, _db.inputs);
  $$ArchivesTableTableManager get archives => $$ArchivesTableTableManager(_db, _db.archives);
  $$ArchiveClassVersionsTableTableManager get archiveClassVersions =>
      $$ArchiveClassVersionsTableTableManager(_db, _db.archiveClassVersions);
  $$ArchiveLocationsTableTableManager get archiveLocations =>
      $$ArchiveLocationsTableTableManager(_db, _db.archiveLocations);
  $$LooseClassesTableTableManager get looseClasses => $$LooseClassesTableTableManager(_db, _db.looseClasses);
  $$FindingsTableTableManager get findings => $$FindingsTableTableManager(_db, _db.findings);
}
