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
  static const VerificationMeta _groupIdMeta = const VerificationMeta('groupId');
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artifactIdMeta = const VerificationMeta('artifactId');
  @override
  late final GeneratedColumn<String> artifactId = GeneratedColumn<String>(
    'artifact_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _multiReleaseMeta = const VerificationMeta('multiRelease');
  @override
  late final GeneratedColumn<bool> multiRelease = GeneratedColumn<bool>(
    'multi_release',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("multi_release" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _signedMeta = const VerificationMeta('signed');
  @override
  late final GeneratedColumn<bool> signed = GeneratedColumn<bool>(
    'signed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("signed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sha256,
    size,
    kind,
    entryCount,
    classCount,
    minClassMajor,
    maxClassMajor,
    groupId,
    artifactId,
    version,
    multiRelease,
    signed,
  ];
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
    if (data.containsKey('group_id')) {
      context.handle(_groupIdMeta, groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta));
    }
    if (data.containsKey('artifact_id')) {
      context.handle(_artifactIdMeta, artifactId.isAcceptableOrUnknown(data['artifact_id']!, _artifactIdMeta));
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('multi_release')) {
      context.handle(_multiReleaseMeta, multiRelease.isAcceptableOrUnknown(data['multi_release']!, _multiReleaseMeta));
    }
    if (data.containsKey('signed')) {
      context.handle(_signedMeta, signed.isAcceptableOrUnknown(data['signed']!, _signedMeta));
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
      groupId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}group_id']),
      artifactId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}artifact_id']),
      version: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}version']),
      multiRelease: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}multi_release'])!,
      signed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}signed'])!,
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

  /// Maven coordinates from the archive's own `pom.properties` (null if none or ambiguous; v4).
  final String? groupId;
  final String? artifactId;
  final String? version;

  /// `Multi-Release: true` in the manifest (v4).
  final bool multiRelease;

  /// Contains JAR signature files (v4).
  final bool signed;
  const ArchiveRow({
    required this.id,
    required this.sha256,
    required this.size,
    required this.kind,
    required this.entryCount,
    required this.classCount,
    this.minClassMajor,
    this.maxClassMajor,
    this.groupId,
    this.artifactId,
    this.version,
    required this.multiRelease,
    required this.signed,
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
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    if (!nullToAbsent || artifactId != null) {
      map['artifact_id'] = Variable<String>(artifactId);
    }
    if (!nullToAbsent || version != null) {
      map['version'] = Variable<String>(version);
    }
    map['multi_release'] = Variable<bool>(multiRelease);
    map['signed'] = Variable<bool>(signed);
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
      groupId: groupId == null && nullToAbsent ? const Value.absent() : Value(groupId),
      artifactId: artifactId == null && nullToAbsent ? const Value.absent() : Value(artifactId),
      version: version == null && nullToAbsent ? const Value.absent() : Value(version),
      multiRelease: Value(multiRelease),
      signed: Value(signed),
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
      groupId: serializer.fromJson<String?>(json['groupId']),
      artifactId: serializer.fromJson<String?>(json['artifactId']),
      version: serializer.fromJson<String?>(json['version']),
      multiRelease: serializer.fromJson<bool>(json['multiRelease']),
      signed: serializer.fromJson<bool>(json['signed']),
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
      'groupId': serializer.toJson<String?>(groupId),
      'artifactId': serializer.toJson<String?>(artifactId),
      'version': serializer.toJson<String?>(version),
      'multiRelease': serializer.toJson<bool>(multiRelease),
      'signed': serializer.toJson<bool>(signed),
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
    Value<String?> groupId = const Value.absent(),
    Value<String?> artifactId = const Value.absent(),
    Value<String?> version = const Value.absent(),
    bool? multiRelease,
    bool? signed,
  }) => ArchiveRow(
    id: id ?? this.id,
    sha256: sha256 ?? this.sha256,
    size: size ?? this.size,
    kind: kind ?? this.kind,
    entryCount: entryCount ?? this.entryCount,
    classCount: classCount ?? this.classCount,
    minClassMajor: minClassMajor.present ? minClassMajor.value : this.minClassMajor,
    maxClassMajor: maxClassMajor.present ? maxClassMajor.value : this.maxClassMajor,
    groupId: groupId.present ? groupId.value : this.groupId,
    artifactId: artifactId.present ? artifactId.value : this.artifactId,
    version: version.present ? version.value : this.version,
    multiRelease: multiRelease ?? this.multiRelease,
    signed: signed ?? this.signed,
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
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      artifactId: data.artifactId.present ? data.artifactId.value : this.artifactId,
      version: data.version.present ? data.version.value : this.version,
      multiRelease: data.multiRelease.present ? data.multiRelease.value : this.multiRelease,
      signed: data.signed.present ? data.signed.value : this.signed,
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
          ..write('maxClassMajor: $maxClassMajor, ')
          ..write('groupId: $groupId, ')
          ..write('artifactId: $artifactId, ')
          ..write('version: $version, ')
          ..write('multiRelease: $multiRelease, ')
          ..write('signed: $signed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sha256,
    size,
    kind,
    entryCount,
    classCount,
    minClassMajor,
    maxClassMajor,
    groupId,
    artifactId,
    version,
    multiRelease,
    signed,
  );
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
          other.maxClassMajor == this.maxClassMajor &&
          other.groupId == this.groupId &&
          other.artifactId == this.artifactId &&
          other.version == this.version &&
          other.multiRelease == this.multiRelease &&
          other.signed == this.signed);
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
  final Value<String?> groupId;
  final Value<String?> artifactId;
  final Value<String?> version;
  final Value<bool> multiRelease;
  final Value<bool> signed;
  const ArchivesCompanion({
    this.id = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.size = const Value.absent(),
    this.kind = const Value.absent(),
    this.entryCount = const Value.absent(),
    this.classCount = const Value.absent(),
    this.minClassMajor = const Value.absent(),
    this.maxClassMajor = const Value.absent(),
    this.groupId = const Value.absent(),
    this.artifactId = const Value.absent(),
    this.version = const Value.absent(),
    this.multiRelease = const Value.absent(),
    this.signed = const Value.absent(),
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
    this.groupId = const Value.absent(),
    this.artifactId = const Value.absent(),
    this.version = const Value.absent(),
    this.multiRelease = const Value.absent(),
    this.signed = const Value.absent(),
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
    Expression<String>? groupId,
    Expression<String>? artifactId,
    Expression<String>? version,
    Expression<bool>? multiRelease,
    Expression<bool>? signed,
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
      if (groupId != null) 'group_id': groupId,
      if (artifactId != null) 'artifact_id': artifactId,
      if (version != null) 'version': version,
      if (multiRelease != null) 'multi_release': multiRelease,
      if (signed != null) 'signed': signed,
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
    Value<String?>? groupId,
    Value<String?>? artifactId,
    Value<String?>? version,
    Value<bool>? multiRelease,
    Value<bool>? signed,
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
      groupId: groupId ?? this.groupId,
      artifactId: artifactId ?? this.artifactId,
      version: version ?? this.version,
      multiRelease: multiRelease ?? this.multiRelease,
      signed: signed ?? this.signed,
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
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (artifactId.present) {
      map['artifact_id'] = Variable<String>(artifactId.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (multiRelease.present) {
      map['multi_release'] = Variable<bool>(multiRelease.value);
    }
    if (signed.present) {
      map['signed'] = Variable<bool>(signed.value);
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
          ..write('maxClassMajor: $maxClassMajor, ')
          ..write('groupId: $groupId, ')
          ..write('artifactId: $artifactId, ')
          ..write('version: $version, ')
          ..write('multiRelease: $multiRelease, ')
          ..write('signed: $signed')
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
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, source, kind, path, detail, createdAt, archiveSha256];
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
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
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
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256']),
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

  /// SHA-256 of the archive the finding belongs to, if the job tracks it (extraction): a rerun for that
  /// archive replaces its findings, and findings of archives no longer in the inventory are removed.
  final String? archiveSha256;
  const FindingRow({
    required this.id,
    required this.source,
    required this.kind,
    required this.path,
    this.detail,
    required this.createdAt,
    this.archiveSha256,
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
    if (!nullToAbsent || archiveSha256 != null) {
      map['archive_sha256'] = Variable<String>(archiveSha256);
    }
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
      archiveSha256: archiveSha256 == null && nullToAbsent ? const Value.absent() : Value(archiveSha256),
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
      archiveSha256: serializer.fromJson<String?>(json['archiveSha256']),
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
      'archiveSha256': serializer.toJson<String?>(archiveSha256),
    };
  }

  FindingRow copyWith({
    int? id,
    String? source,
    String? kind,
    String? path,
    Value<String?> detail = const Value.absent(),
    DateTime? createdAt,
    Value<String?> archiveSha256 = const Value.absent(),
  }) => FindingRow(
    id: id ?? this.id,
    source: source ?? this.source,
    kind: kind ?? this.kind,
    path: path ?? this.path,
    detail: detail.present ? detail.value : this.detail,
    createdAt: createdAt ?? this.createdAt,
    archiveSha256: archiveSha256.present ? archiveSha256.value : this.archiveSha256,
  );
  FindingRow copyWithCompanion(FindingsCompanion data) {
    return FindingRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      kind: data.kind.present ? data.kind.value : this.kind,
      path: data.path.present ? data.path.value : this.path,
      detail: data.detail.present ? data.detail.value : this.detail,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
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
          ..write('createdAt: $createdAt, ')
          ..write('archiveSha256: $archiveSha256')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, source, kind, path, detail, createdAt, archiveSha256);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FindingRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.kind == this.kind &&
          other.path == this.path &&
          other.detail == this.detail &&
          other.createdAt == this.createdAt &&
          other.archiveSha256 == this.archiveSha256);
}

class FindingsCompanion extends UpdateCompanion<FindingRow> {
  final Value<int> id;
  final Value<String> source;
  final Value<String> kind;
  final Value<String> path;
  final Value<String?> detail;
  final Value<DateTime> createdAt;
  final Value<String?> archiveSha256;
  const FindingsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.kind = const Value.absent(),
    this.path = const Value.absent(),
    this.detail = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.archiveSha256 = const Value.absent(),
  });
  FindingsCompanion.insert({
    this.id = const Value.absent(),
    required String source,
    required String kind,
    required String path,
    this.detail = const Value.absent(),
    required DateTime createdAt,
    this.archiveSha256 = const Value.absent(),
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
    Expression<String>? archiveSha256,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (kind != null) 'kind': kind,
      if (path != null) 'path': path,
      if (detail != null) 'detail': detail,
      if (createdAt != null) 'created_at': createdAt,
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
    });
  }

  FindingsCompanion copyWith({
    Value<int>? id,
    Value<String>? source,
    Value<String>? kind,
    Value<String>? path,
    Value<String?>? detail,
    Value<DateTime>? createdAt,
    Value<String?>? archiveSha256,
  }) {
    return FindingsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      kind: kind ?? this.kind,
      path: path ?? this.path,
      detail: detail ?? this.detail,
      createdAt: createdAt ?? this.createdAt,
      archiveSha256: archiveSha256 ?? this.archiveSha256,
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
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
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
          ..write('createdAt: $createdAt, ')
          ..write('archiveSha256: $archiveSha256')
          ..write(')'))
        .toString();
  }
}

class $ExtractedArchivesTable extends ExtractedArchives with TableInfo<$ExtractedArchivesTable, ExtractedArchiveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExtractedArchivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileCountMeta = const VerificationMeta('fileCount');
  @override
  late final GeneratedColumn<int> fileCount = GeneratedColumn<int>(
    'file_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _byteCountMeta = const VerificationMeta('byteCount');
  @override
  late final GeneratedColumn<int> byteCount = GeneratedColumn<int>(
    'byte_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _problemCountMeta = const VerificationMeta('problemCount');
  @override
  late final GeneratedColumn<int> problemCount = GeneratedColumn<int>(
    'problem_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extractedAtMeta = const VerificationMeta('extractedAt');
  @override
  late final GeneratedColumn<DateTime> extractedAt = GeneratedColumn<DateTime>(
    'extracted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sha256, fileCount, byteCount, problemCount, extractedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'extracted_archives';
  @override
  VerificationContext validateIntegrity(Insertable<ExtractedArchiveRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('file_count')) {
      context.handle(_fileCountMeta, fileCount.isAcceptableOrUnknown(data['file_count']!, _fileCountMeta));
    } else if (isInserting) {
      context.missing(_fileCountMeta);
    }
    if (data.containsKey('byte_count')) {
      context.handle(_byteCountMeta, byteCount.isAcceptableOrUnknown(data['byte_count']!, _byteCountMeta));
    } else if (isInserting) {
      context.missing(_byteCountMeta);
    }
    if (data.containsKey('problem_count')) {
      context.handle(_problemCountMeta, problemCount.isAcceptableOrUnknown(data['problem_count']!, _problemCountMeta));
    } else if (isInserting) {
      context.missing(_problemCountMeta);
    }
    if (data.containsKey('extracted_at')) {
      context.handle(_extractedAtMeta, extractedAt.isAcceptableOrUnknown(data['extracted_at']!, _extractedAtMeta));
    } else if (isInserting) {
      context.missing(_extractedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sha256};
  @override
  ExtractedArchiveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExtractedArchiveRow(
      sha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sha256'])!,
      fileCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}file_count'])!,
      byteCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}byte_count'])!,
      problemCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}problem_count'])!,
      extractedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}extracted_at'])!,
    );
  }

  @override
  $ExtractedArchivesTable createAlias(String alias) {
    return $ExtractedArchivesTable(attachedDatabase, alias);
  }
}

class ExtractedArchiveRow extends DataClass implements Insertable<ExtractedArchiveRow> {
  final String sha256;
  final int fileCount;
  final int byteCount;

  /// Entries skipped or not matching their checksum.
  final int problemCount;
  final DateTime extractedAt;
  const ExtractedArchiveRow({
    required this.sha256,
    required this.fileCount,
    required this.byteCount,
    required this.problemCount,
    required this.extractedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sha256'] = Variable<String>(sha256);
    map['file_count'] = Variable<int>(fileCount);
    map['byte_count'] = Variable<int>(byteCount);
    map['problem_count'] = Variable<int>(problemCount);
    map['extracted_at'] = Variable<DateTime>(extractedAt);
    return map;
  }

  ExtractedArchivesCompanion toCompanion(bool nullToAbsent) {
    return ExtractedArchivesCompanion(
      sha256: Value(sha256),
      fileCount: Value(fileCount),
      byteCount: Value(byteCount),
      problemCount: Value(problemCount),
      extractedAt: Value(extractedAt),
    );
  }

  factory ExtractedArchiveRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExtractedArchiveRow(
      sha256: serializer.fromJson<String>(json['sha256']),
      fileCount: serializer.fromJson<int>(json['fileCount']),
      byteCount: serializer.fromJson<int>(json['byteCount']),
      problemCount: serializer.fromJson<int>(json['problemCount']),
      extractedAt: serializer.fromJson<DateTime>(json['extractedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sha256': serializer.toJson<String>(sha256),
      'fileCount': serializer.toJson<int>(fileCount),
      'byteCount': serializer.toJson<int>(byteCount),
      'problemCount': serializer.toJson<int>(problemCount),
      'extractedAt': serializer.toJson<DateTime>(extractedAt),
    };
  }

  ExtractedArchiveRow copyWith({
    String? sha256,
    int? fileCount,
    int? byteCount,
    int? problemCount,
    DateTime? extractedAt,
  }) => ExtractedArchiveRow(
    sha256: sha256 ?? this.sha256,
    fileCount: fileCount ?? this.fileCount,
    byteCount: byteCount ?? this.byteCount,
    problemCount: problemCount ?? this.problemCount,
    extractedAt: extractedAt ?? this.extractedAt,
  );
  ExtractedArchiveRow copyWithCompanion(ExtractedArchivesCompanion data) {
    return ExtractedArchiveRow(
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      fileCount: data.fileCount.present ? data.fileCount.value : this.fileCount,
      byteCount: data.byteCount.present ? data.byteCount.value : this.byteCount,
      problemCount: data.problemCount.present ? data.problemCount.value : this.problemCount,
      extractedAt: data.extractedAt.present ? data.extractedAt.value : this.extractedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExtractedArchiveRow(')
          ..write('sha256: $sha256, ')
          ..write('fileCount: $fileCount, ')
          ..write('byteCount: $byteCount, ')
          ..write('problemCount: $problemCount, ')
          ..write('extractedAt: $extractedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sha256, fileCount, byteCount, problemCount, extractedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExtractedArchiveRow &&
          other.sha256 == this.sha256 &&
          other.fileCount == this.fileCount &&
          other.byteCount == this.byteCount &&
          other.problemCount == this.problemCount &&
          other.extractedAt == this.extractedAt);
}

class ExtractedArchivesCompanion extends UpdateCompanion<ExtractedArchiveRow> {
  final Value<String> sha256;
  final Value<int> fileCount;
  final Value<int> byteCount;
  final Value<int> problemCount;
  final Value<DateTime> extractedAt;
  final Value<int> rowid;
  const ExtractedArchivesCompanion({
    this.sha256 = const Value.absent(),
    this.fileCount = const Value.absent(),
    this.byteCount = const Value.absent(),
    this.problemCount = const Value.absent(),
    this.extractedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExtractedArchivesCompanion.insert({
    required String sha256,
    required int fileCount,
    required int byteCount,
    required int problemCount,
    required DateTime extractedAt,
    this.rowid = const Value.absent(),
  }) : sha256 = Value(sha256),
       fileCount = Value(fileCount),
       byteCount = Value(byteCount),
       problemCount = Value(problemCount),
       extractedAt = Value(extractedAt);
  static Insertable<ExtractedArchiveRow> custom({
    Expression<String>? sha256,
    Expression<int>? fileCount,
    Expression<int>? byteCount,
    Expression<int>? problemCount,
    Expression<DateTime>? extractedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sha256 != null) 'sha256': sha256,
      if (fileCount != null) 'file_count': fileCount,
      if (byteCount != null) 'byte_count': byteCount,
      if (problemCount != null) 'problem_count': problemCount,
      if (extractedAt != null) 'extracted_at': extractedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExtractedArchivesCompanion copyWith({
    Value<String>? sha256,
    Value<int>? fileCount,
    Value<int>? byteCount,
    Value<int>? problemCount,
    Value<DateTime>? extractedAt,
    Value<int>? rowid,
  }) {
    return ExtractedArchivesCompanion(
      sha256: sha256 ?? this.sha256,
      fileCount: fileCount ?? this.fileCount,
      byteCount: byteCount ?? this.byteCount,
      problemCount: problemCount ?? this.problemCount,
      extractedAt: extractedAt ?? this.extractedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (fileCount.present) {
      map['file_count'] = Variable<int>(fileCount.value);
    }
    if (byteCount.present) {
      map['byte_count'] = Variable<int>(byteCount.value);
    }
    if (problemCount.present) {
      map['problem_count'] = Variable<int>(problemCount.value);
    }
    if (extractedAt.present) {
      map['extracted_at'] = Variable<DateTime>(extractedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExtractedArchivesCompanion(')
          ..write('sha256: $sha256, ')
          ..write('fileCount: $fileCount, ')
          ..write('byteCount: $byteCount, ')
          ..write('problemCount: $problemCount, ')
          ..write('extractedAt: $extractedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExtractedEntriesTable extends ExtractedEntries with TableInfo<$ExtractedEntriesTable, ExtractedEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExtractedEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES extracted_archives (sha256) ON DELETE CASCADE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diskPathMeta = const VerificationMeta('diskPath');
  @override
  late final GeneratedColumn<String> diskPath = GeneratedColumn<String>(
    'disk_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDirectoryMeta = const VerificationMeta('isDirectory');
  @override
  late final GeneratedColumn<bool> isDirectory = GeneratedColumn<bool>(
    'is_directory',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_directory" IN (0, 1))'),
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
  static const VerificationMeta _crc32Meta = const VerificationMeta('crc32');
  @override
  late final GeneratedColumn<int> crc32 = GeneratedColumn<int>(
    'crc32',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verifiedMeta = const VerificationMeta('verified');
  @override
  late final GeneratedColumn<bool> verified = GeneratedColumn<bool>(
    'verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("verified" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, archiveSha256, name, diskPath, isDirectory, size, crc32, verified];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'extracted_entries';
  @override
  VerificationContext validateIntegrity(Insertable<ExtractedEntryRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_archiveSha256Meta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('disk_path')) {
      context.handle(_diskPathMeta, diskPath.isAcceptableOrUnknown(data['disk_path']!, _diskPathMeta));
    }
    if (data.containsKey('is_directory')) {
      context.handle(_isDirectoryMeta, isDirectory.isAcceptableOrUnknown(data['is_directory']!, _isDirectoryMeta));
    } else if (isInserting) {
      context.missing(_isDirectoryMeta);
    }
    if (data.containsKey('size')) {
      context.handle(_sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('crc32')) {
      context.handle(_crc32Meta, crc32.isAcceptableOrUnknown(data['crc32']!, _crc32Meta));
    } else if (isInserting) {
      context.missing(_crc32Meta);
    }
    if (data.containsKey('verified')) {
      context.handle(_verifiedMeta, verified.isAcceptableOrUnknown(data['verified']!, _verifiedMeta));
    } else if (isInserting) {
      context.missing(_verifiedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExtractedEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExtractedEntryRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      diskPath: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}disk_path']),
      isDirectory: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_directory'])!,
      size: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      crc32: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}crc32'])!,
      verified: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}verified'])!,
    );
  }

  @override
  $ExtractedEntriesTable createAlias(String alias) {
    return $ExtractedEntriesTable(attachedDatabase, alias);
  }
}

class ExtractedEntryRow extends DataClass implements Insertable<ExtractedEntryRow> {
  final int id;
  final String archiveSha256;

  /// Original entry name as stored in the archive.
  final String name;

  /// Path below `extracted/<sha256>/` (`/`-separated) if it differs from [name] (without trailing `/`).
  final String? diskPath;
  final bool isDirectory;
  final int size;
  final int crc32;

  /// `false` if the bytes don't match the CRC32/size declared in the archive (kept as read).
  final bool verified;
  const ExtractedEntryRow({
    required this.id,
    required this.archiveSha256,
    required this.name,
    this.diskPath,
    required this.isDirectory,
    required this.size,
    required this.crc32,
    required this.verified,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['archive_sha256'] = Variable<String>(archiveSha256);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || diskPath != null) {
      map['disk_path'] = Variable<String>(diskPath);
    }
    map['is_directory'] = Variable<bool>(isDirectory);
    map['size'] = Variable<int>(size);
    map['crc32'] = Variable<int>(crc32);
    map['verified'] = Variable<bool>(verified);
    return map;
  }

  ExtractedEntriesCompanion toCompanion(bool nullToAbsent) {
    return ExtractedEntriesCompanion(
      id: Value(id),
      archiveSha256: Value(archiveSha256),
      name: Value(name),
      diskPath: diskPath == null && nullToAbsent ? const Value.absent() : Value(diskPath),
      isDirectory: Value(isDirectory),
      size: Value(size),
      crc32: Value(crc32),
      verified: Value(verified),
    );
  }

  factory ExtractedEntryRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExtractedEntryRow(
      id: serializer.fromJson<int>(json['id']),
      archiveSha256: serializer.fromJson<String>(json['archiveSha256']),
      name: serializer.fromJson<String>(json['name']),
      diskPath: serializer.fromJson<String?>(json['diskPath']),
      isDirectory: serializer.fromJson<bool>(json['isDirectory']),
      size: serializer.fromJson<int>(json['size']),
      crc32: serializer.fromJson<int>(json['crc32']),
      verified: serializer.fromJson<bool>(json['verified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'archiveSha256': serializer.toJson<String>(archiveSha256),
      'name': serializer.toJson<String>(name),
      'diskPath': serializer.toJson<String?>(diskPath),
      'isDirectory': serializer.toJson<bool>(isDirectory),
      'size': serializer.toJson<int>(size),
      'crc32': serializer.toJson<int>(crc32),
      'verified': serializer.toJson<bool>(verified),
    };
  }

  ExtractedEntryRow copyWith({
    int? id,
    String? archiveSha256,
    String? name,
    Value<String?> diskPath = const Value.absent(),
    bool? isDirectory,
    int? size,
    int? crc32,
    bool? verified,
  }) => ExtractedEntryRow(
    id: id ?? this.id,
    archiveSha256: archiveSha256 ?? this.archiveSha256,
    name: name ?? this.name,
    diskPath: diskPath.present ? diskPath.value : this.diskPath,
    isDirectory: isDirectory ?? this.isDirectory,
    size: size ?? this.size,
    crc32: crc32 ?? this.crc32,
    verified: verified ?? this.verified,
  );
  ExtractedEntryRow copyWithCompanion(ExtractedEntriesCompanion data) {
    return ExtractedEntryRow(
      id: data.id.present ? data.id.value : this.id,
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
      name: data.name.present ? data.name.value : this.name,
      diskPath: data.diskPath.present ? data.diskPath.value : this.diskPath,
      isDirectory: data.isDirectory.present ? data.isDirectory.value : this.isDirectory,
      size: data.size.present ? data.size.value : this.size,
      crc32: data.crc32.present ? data.crc32.value : this.crc32,
      verified: data.verified.present ? data.verified.value : this.verified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExtractedEntryRow(')
          ..write('id: $id, ')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('name: $name, ')
          ..write('diskPath: $diskPath, ')
          ..write('isDirectory: $isDirectory, ')
          ..write('size: $size, ')
          ..write('crc32: $crc32, ')
          ..write('verified: $verified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, archiveSha256, name, diskPath, isDirectory, size, crc32, verified);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExtractedEntryRow &&
          other.id == this.id &&
          other.archiveSha256 == this.archiveSha256 &&
          other.name == this.name &&
          other.diskPath == this.diskPath &&
          other.isDirectory == this.isDirectory &&
          other.size == this.size &&
          other.crc32 == this.crc32 &&
          other.verified == this.verified);
}

class ExtractedEntriesCompanion extends UpdateCompanion<ExtractedEntryRow> {
  final Value<int> id;
  final Value<String> archiveSha256;
  final Value<String> name;
  final Value<String?> diskPath;
  final Value<bool> isDirectory;
  final Value<int> size;
  final Value<int> crc32;
  final Value<bool> verified;
  const ExtractedEntriesCompanion({
    this.id = const Value.absent(),
    this.archiveSha256 = const Value.absent(),
    this.name = const Value.absent(),
    this.diskPath = const Value.absent(),
    this.isDirectory = const Value.absent(),
    this.size = const Value.absent(),
    this.crc32 = const Value.absent(),
    this.verified = const Value.absent(),
  });
  ExtractedEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String archiveSha256,
    required String name,
    this.diskPath = const Value.absent(),
    required bool isDirectory,
    required int size,
    required int crc32,
    required bool verified,
  }) : archiveSha256 = Value(archiveSha256),
       name = Value(name),
       isDirectory = Value(isDirectory),
       size = Value(size),
       crc32 = Value(crc32),
       verified = Value(verified);
  static Insertable<ExtractedEntryRow> custom({
    Expression<int>? id,
    Expression<String>? archiveSha256,
    Expression<String>? name,
    Expression<String>? diskPath,
    Expression<bool>? isDirectory,
    Expression<int>? size,
    Expression<int>? crc32,
    Expression<bool>? verified,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
      if (name != null) 'name': name,
      if (diskPath != null) 'disk_path': diskPath,
      if (isDirectory != null) 'is_directory': isDirectory,
      if (size != null) 'size': size,
      if (crc32 != null) 'crc32': crc32,
      if (verified != null) 'verified': verified,
    });
  }

  ExtractedEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? archiveSha256,
    Value<String>? name,
    Value<String?>? diskPath,
    Value<bool>? isDirectory,
    Value<int>? size,
    Value<int>? crc32,
    Value<bool>? verified,
  }) {
    return ExtractedEntriesCompanion(
      id: id ?? this.id,
      archiveSha256: archiveSha256 ?? this.archiveSha256,
      name: name ?? this.name,
      diskPath: diskPath ?? this.diskPath,
      isDirectory: isDirectory ?? this.isDirectory,
      size: size ?? this.size,
      crc32: crc32 ?? this.crc32,
      verified: verified ?? this.verified,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (diskPath.present) {
      map['disk_path'] = Variable<String>(diskPath.value);
    }
    if (isDirectory.present) {
      map['is_directory'] = Variable<bool>(isDirectory.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (crc32.present) {
      map['crc32'] = Variable<int>(crc32.value);
    }
    if (verified.present) {
      map['verified'] = Variable<bool>(verified.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExtractedEntriesCompanion(')
          ..write('id: $id, ')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('name: $name, ')
          ..write('diskPath: $diskPath, ')
          ..write('isDirectory: $isDirectory, ')
          ..write('size: $size, ')
          ..write('crc32: $crc32, ')
          ..write('verified: $verified')
          ..write(')'))
        .toString();
  }
}

class $DecompiledClassesTable extends DecompiledClasses with TableInfo<$DecompiledClassesTable, DecompiledClassRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecompiledClassesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryNameMeta = const VerificationMeta('entryName');
  @override
  late final GeneratedColumn<String> entryName = GeneratedColumn<String>(
    'entry_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _engineMeta = const VerificationMeta('engine');
  @override
  late final GeneratedColumn<String> engine = GeneratedColumn<String>(
    'engine',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decompiledAtMeta = const VerificationMeta('decompiledAt');
  @override
  late final GeneratedColumn<DateTime> decompiledAt = GeneratedColumn<DateTime>(
    'decompiled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [archiveSha256, entryName, engine, source, error, decompiledAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decompiled_classes';
  @override
  VerificationContext validateIntegrity(Insertable<DecompiledClassRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_archiveSha256Meta);
    }
    if (data.containsKey('entry_name')) {
      context.handle(_entryNameMeta, entryName.isAcceptableOrUnknown(data['entry_name']!, _entryNameMeta));
    } else if (isInserting) {
      context.missing(_entryNameMeta);
    }
    if (data.containsKey('engine')) {
      context.handle(_engineMeta, engine.isAcceptableOrUnknown(data['engine']!, _engineMeta));
    } else if (isInserting) {
      context.missing(_engineMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta, source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('error')) {
      context.handle(_errorMeta, error.isAcceptableOrUnknown(data['error']!, _errorMeta));
    }
    if (data.containsKey('decompiled_at')) {
      context.handle(_decompiledAtMeta, decompiledAt.isAcceptableOrUnknown(data['decompiled_at']!, _decompiledAtMeta));
    } else if (isInserting) {
      context.missing(_decompiledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {archiveSha256, entryName};
  @override
  DecompiledClassRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecompiledClassRow(
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256'])!,
      entryName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entry_name'])!,
      engine: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}engine'])!,
      source: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source']),
      error: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}error']),
      decompiledAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}decompiled_at'])!,
    );
  }

  @override
  $DecompiledClassesTable createAlias(String alias) {
    return $DecompiledClassesTable(attachedDatabase, alias);
  }
}

class DecompiledClassRow extends DataClass implements Insertable<DecompiledClassRow> {
  final String archiveSha256;

  /// Entry name of the top-level class (`com/acme/Foo.class`).
  final String entryName;

  /// `vineflower`, `cfr` (fallback) or `none` (both failed; [source] is null).
  final String engine;
  final String? source;

  /// Why Vineflower (and CFR) failed, if they did.
  final String? error;
  final DateTime decompiledAt;
  const DecompiledClassRow({
    required this.archiveSha256,
    required this.entryName,
    required this.engine,
    this.source,
    this.error,
    required this.decompiledAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['archive_sha256'] = Variable<String>(archiveSha256);
    map['entry_name'] = Variable<String>(entryName);
    map['engine'] = Variable<String>(engine);
    if (!nullToAbsent || source != null) {
      map['source'] = Variable<String>(source);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['decompiled_at'] = Variable<DateTime>(decompiledAt);
    return map;
  }

  DecompiledClassesCompanion toCompanion(bool nullToAbsent) {
    return DecompiledClassesCompanion(
      archiveSha256: Value(archiveSha256),
      entryName: Value(entryName),
      engine: Value(engine),
      source: source == null && nullToAbsent ? const Value.absent() : Value(source),
      error: error == null && nullToAbsent ? const Value.absent() : Value(error),
      decompiledAt: Value(decompiledAt),
    );
  }

  factory DecompiledClassRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecompiledClassRow(
      archiveSha256: serializer.fromJson<String>(json['archiveSha256']),
      entryName: serializer.fromJson<String>(json['entryName']),
      engine: serializer.fromJson<String>(json['engine']),
      source: serializer.fromJson<String?>(json['source']),
      error: serializer.fromJson<String?>(json['error']),
      decompiledAt: serializer.fromJson<DateTime>(json['decompiledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'archiveSha256': serializer.toJson<String>(archiveSha256),
      'entryName': serializer.toJson<String>(entryName),
      'engine': serializer.toJson<String>(engine),
      'source': serializer.toJson<String?>(source),
      'error': serializer.toJson<String?>(error),
      'decompiledAt': serializer.toJson<DateTime>(decompiledAt),
    };
  }

  DecompiledClassRow copyWith({
    String? archiveSha256,
    String? entryName,
    String? engine,
    Value<String?> source = const Value.absent(),
    Value<String?> error = const Value.absent(),
    DateTime? decompiledAt,
  }) => DecompiledClassRow(
    archiveSha256: archiveSha256 ?? this.archiveSha256,
    entryName: entryName ?? this.entryName,
    engine: engine ?? this.engine,
    source: source.present ? source.value : this.source,
    error: error.present ? error.value : this.error,
    decompiledAt: decompiledAt ?? this.decompiledAt,
  );
  DecompiledClassRow copyWithCompanion(DecompiledClassesCompanion data) {
    return DecompiledClassRow(
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
      entryName: data.entryName.present ? data.entryName.value : this.entryName,
      engine: data.engine.present ? data.engine.value : this.engine,
      source: data.source.present ? data.source.value : this.source,
      error: data.error.present ? data.error.value : this.error,
      decompiledAt: data.decompiledAt.present ? data.decompiledAt.value : this.decompiledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecompiledClassRow(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('engine: $engine, ')
          ..write('source: $source, ')
          ..write('error: $error, ')
          ..write('decompiledAt: $decompiledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(archiveSha256, entryName, engine, source, error, decompiledAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecompiledClassRow &&
          other.archiveSha256 == this.archiveSha256 &&
          other.entryName == this.entryName &&
          other.engine == this.engine &&
          other.source == this.source &&
          other.error == this.error &&
          other.decompiledAt == this.decompiledAt);
}

class DecompiledClassesCompanion extends UpdateCompanion<DecompiledClassRow> {
  final Value<String> archiveSha256;
  final Value<String> entryName;
  final Value<String> engine;
  final Value<String?> source;
  final Value<String?> error;
  final Value<DateTime> decompiledAt;
  final Value<int> rowid;
  const DecompiledClassesCompanion({
    this.archiveSha256 = const Value.absent(),
    this.entryName = const Value.absent(),
    this.engine = const Value.absent(),
    this.source = const Value.absent(),
    this.error = const Value.absent(),
    this.decompiledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecompiledClassesCompanion.insert({
    required String archiveSha256,
    required String entryName,
    required String engine,
    this.source = const Value.absent(),
    this.error = const Value.absent(),
    required DateTime decompiledAt,
    this.rowid = const Value.absent(),
  }) : archiveSha256 = Value(archiveSha256),
       entryName = Value(entryName),
       engine = Value(engine),
       decompiledAt = Value(decompiledAt);
  static Insertable<DecompiledClassRow> custom({
    Expression<String>? archiveSha256,
    Expression<String>? entryName,
    Expression<String>? engine,
    Expression<String>? source,
    Expression<String>? error,
    Expression<DateTime>? decompiledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
      if (entryName != null) 'entry_name': entryName,
      if (engine != null) 'engine': engine,
      if (source != null) 'source': source,
      if (error != null) 'error': error,
      if (decompiledAt != null) 'decompiled_at': decompiledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecompiledClassesCompanion copyWith({
    Value<String>? archiveSha256,
    Value<String>? entryName,
    Value<String>? engine,
    Value<String?>? source,
    Value<String?>? error,
    Value<DateTime>? decompiledAt,
    Value<int>? rowid,
  }) {
    return DecompiledClassesCompanion(
      archiveSha256: archiveSha256 ?? this.archiveSha256,
      entryName: entryName ?? this.entryName,
      engine: engine ?? this.engine,
      source: source ?? this.source,
      error: error ?? this.error,
      decompiledAt: decompiledAt ?? this.decompiledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
    }
    if (entryName.present) {
      map['entry_name'] = Variable<String>(entryName.value);
    }
    if (engine.present) {
      map['engine'] = Variable<String>(engine.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (decompiledAt.present) {
      map['decompiled_at'] = Variable<DateTime>(decompiledAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecompiledClassesCompanion(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('engine: $engine, ')
          ..write('source: $source, ')
          ..write('error: $error, ')
          ..write('decompiledAt: $decompiledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DecompiledArchivesTable extends DecompiledArchives
    with TableInfo<$DecompiledArchivesTable, DecompiledArchiveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecompiledArchivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _failedCountMeta = const VerificationMeta('failedCount');
  @override
  late final GeneratedColumn<int> failedCount = GeneratedColumn<int>(
    'failed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decompiledAtMeta = const VerificationMeta('decompiledAt');
  @override
  late final GeneratedColumn<DateTime> decompiledAt = GeneratedColumn<DateTime>(
    'decompiled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sha256, classCount, failedCount, decompiledAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decompiled_archives';
  @override
  VerificationContext validateIntegrity(Insertable<DecompiledArchiveRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('class_count')) {
      context.handle(_classCountMeta, classCount.isAcceptableOrUnknown(data['class_count']!, _classCountMeta));
    } else if (isInserting) {
      context.missing(_classCountMeta);
    }
    if (data.containsKey('failed_count')) {
      context.handle(_failedCountMeta, failedCount.isAcceptableOrUnknown(data['failed_count']!, _failedCountMeta));
    } else if (isInserting) {
      context.missing(_failedCountMeta);
    }
    if (data.containsKey('decompiled_at')) {
      context.handle(_decompiledAtMeta, decompiledAt.isAcceptableOrUnknown(data['decompiled_at']!, _decompiledAtMeta));
    } else if (isInserting) {
      context.missing(_decompiledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sha256};
  @override
  DecompiledArchiveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecompiledArchiveRow(
      sha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sha256'])!,
      classCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}class_count'])!,
      failedCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}failed_count'])!,
      decompiledAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}decompiled_at'])!,
    );
  }

  @override
  $DecompiledArchivesTable createAlias(String alias) {
    return $DecompiledArchivesTable(attachedDatabase, alias);
  }
}

class DecompiledArchiveRow extends DataClass implements Insertable<DecompiledArchiveRow> {
  final String sha256;

  /// Top-level classes and how many of them failed.
  final int classCount;
  final int failedCount;
  final DateTime decompiledAt;
  const DecompiledArchiveRow({
    required this.sha256,
    required this.classCount,
    required this.failedCount,
    required this.decompiledAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sha256'] = Variable<String>(sha256);
    map['class_count'] = Variable<int>(classCount);
    map['failed_count'] = Variable<int>(failedCount);
    map['decompiled_at'] = Variable<DateTime>(decompiledAt);
    return map;
  }

  DecompiledArchivesCompanion toCompanion(bool nullToAbsent) {
    return DecompiledArchivesCompanion(
      sha256: Value(sha256),
      classCount: Value(classCount),
      failedCount: Value(failedCount),
      decompiledAt: Value(decompiledAt),
    );
  }

  factory DecompiledArchiveRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecompiledArchiveRow(
      sha256: serializer.fromJson<String>(json['sha256']),
      classCount: serializer.fromJson<int>(json['classCount']),
      failedCount: serializer.fromJson<int>(json['failedCount']),
      decompiledAt: serializer.fromJson<DateTime>(json['decompiledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sha256': serializer.toJson<String>(sha256),
      'classCount': serializer.toJson<int>(classCount),
      'failedCount': serializer.toJson<int>(failedCount),
      'decompiledAt': serializer.toJson<DateTime>(decompiledAt),
    };
  }

  DecompiledArchiveRow copyWith({String? sha256, int? classCount, int? failedCount, DateTime? decompiledAt}) =>
      DecompiledArchiveRow(
        sha256: sha256 ?? this.sha256,
        classCount: classCount ?? this.classCount,
        failedCount: failedCount ?? this.failedCount,
        decompiledAt: decompiledAt ?? this.decompiledAt,
      );
  DecompiledArchiveRow copyWithCompanion(DecompiledArchivesCompanion data) {
    return DecompiledArchiveRow(
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      classCount: data.classCount.present ? data.classCount.value : this.classCount,
      failedCount: data.failedCount.present ? data.failedCount.value : this.failedCount,
      decompiledAt: data.decompiledAt.present ? data.decompiledAt.value : this.decompiledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecompiledArchiveRow(')
          ..write('sha256: $sha256, ')
          ..write('classCount: $classCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('decompiledAt: $decompiledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sha256, classCount, failedCount, decompiledAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecompiledArchiveRow &&
          other.sha256 == this.sha256 &&
          other.classCount == this.classCount &&
          other.failedCount == this.failedCount &&
          other.decompiledAt == this.decompiledAt);
}

class DecompiledArchivesCompanion extends UpdateCompanion<DecompiledArchiveRow> {
  final Value<String> sha256;
  final Value<int> classCount;
  final Value<int> failedCount;
  final Value<DateTime> decompiledAt;
  final Value<int> rowid;
  const DecompiledArchivesCompanion({
    this.sha256 = const Value.absent(),
    this.classCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.decompiledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecompiledArchivesCompanion.insert({
    required String sha256,
    required int classCount,
    required int failedCount,
    required DateTime decompiledAt,
    this.rowid = const Value.absent(),
  }) : sha256 = Value(sha256),
       classCount = Value(classCount),
       failedCount = Value(failedCount),
       decompiledAt = Value(decompiledAt);
  static Insertable<DecompiledArchiveRow> custom({
    Expression<String>? sha256,
    Expression<int>? classCount,
    Expression<int>? failedCount,
    Expression<DateTime>? decompiledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sha256 != null) 'sha256': sha256,
      if (classCount != null) 'class_count': classCount,
      if (failedCount != null) 'failed_count': failedCount,
      if (decompiledAt != null) 'decompiled_at': decompiledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecompiledArchivesCompanion copyWith({
    Value<String>? sha256,
    Value<int>? classCount,
    Value<int>? failedCount,
    Value<DateTime>? decompiledAt,
    Value<int>? rowid,
  }) {
    return DecompiledArchivesCompanion(
      sha256: sha256 ?? this.sha256,
      classCount: classCount ?? this.classCount,
      failedCount: failedCount ?? this.failedCount,
      decompiledAt: decompiledAt ?? this.decompiledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (classCount.present) {
      map['class_count'] = Variable<int>(classCount.value);
    }
    if (failedCount.present) {
      map['failed_count'] = Variable<int>(failedCount.value);
    }
    if (decompiledAt.present) {
      map['decompiled_at'] = Variable<DateTime>(decompiledAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecompiledArchivesCompanion(')
          ..write('sha256: $sha256, ')
          ..write('classCount: $classCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('decompiledAt: $decompiledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexedArchivesTable extends IndexedArchives with TableInfo<$IndexedArchivesTable, IndexedArchiveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexedArchivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _refCountMeta = const VerificationMeta('refCount');
  @override
  late final GeneratedColumn<int> refCount = GeneratedColumn<int>(
    'ref_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta('indexedAt');
  @override
  late final GeneratedColumn<DateTime> indexedAt = GeneratedColumn<DateTime>(
    'indexed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sha256, classCount, refCount, indexedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'indexed_archives';
  @override
  VerificationContext validateIntegrity(Insertable<IndexedArchiveRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('class_count')) {
      context.handle(_classCountMeta, classCount.isAcceptableOrUnknown(data['class_count']!, _classCountMeta));
    } else if (isInserting) {
      context.missing(_classCountMeta);
    }
    if (data.containsKey('ref_count')) {
      context.handle(_refCountMeta, refCount.isAcceptableOrUnknown(data['ref_count']!, _refCountMeta));
    } else if (isInserting) {
      context.missing(_refCountMeta);
    }
    if (data.containsKey('indexed_at')) {
      context.handle(_indexedAtMeta, indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta));
    } else if (isInserting) {
      context.missing(_indexedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sha256};
  @override
  IndexedArchiveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexedArchiveRow(
      sha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sha256'])!,
      classCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}class_count'])!,
      refCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ref_count'])!,
      indexedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}indexed_at'])!,
    );
  }

  @override
  $IndexedArchivesTable createAlias(String alias) {
    return $IndexedArchivesTable(attachedDatabase, alias);
  }
}

class IndexedArchiveRow extends DataClass implements Insertable<IndexedArchiveRow> {
  final String sha256;
  final int classCount;

  /// Stored references (distinct per class and target).
  final int refCount;
  final DateTime indexedAt;
  const IndexedArchiveRow({
    required this.sha256,
    required this.classCount,
    required this.refCount,
    required this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sha256'] = Variable<String>(sha256);
    map['class_count'] = Variable<int>(classCount);
    map['ref_count'] = Variable<int>(refCount);
    map['indexed_at'] = Variable<DateTime>(indexedAt);
    return map;
  }

  IndexedArchivesCompanion toCompanion(bool nullToAbsent) {
    return IndexedArchivesCompanion(
      sha256: Value(sha256),
      classCount: Value(classCount),
      refCount: Value(refCount),
      indexedAt: Value(indexedAt),
    );
  }

  factory IndexedArchiveRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexedArchiveRow(
      sha256: serializer.fromJson<String>(json['sha256']),
      classCount: serializer.fromJson<int>(json['classCount']),
      refCount: serializer.fromJson<int>(json['refCount']),
      indexedAt: serializer.fromJson<DateTime>(json['indexedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sha256': serializer.toJson<String>(sha256),
      'classCount': serializer.toJson<int>(classCount),
      'refCount': serializer.toJson<int>(refCount),
      'indexedAt': serializer.toJson<DateTime>(indexedAt),
    };
  }

  IndexedArchiveRow copyWith({String? sha256, int? classCount, int? refCount, DateTime? indexedAt}) =>
      IndexedArchiveRow(
        sha256: sha256 ?? this.sha256,
        classCount: classCount ?? this.classCount,
        refCount: refCount ?? this.refCount,
        indexedAt: indexedAt ?? this.indexedAt,
      );
  IndexedArchiveRow copyWithCompanion(IndexedArchivesCompanion data) {
    return IndexedArchiveRow(
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      classCount: data.classCount.present ? data.classCount.value : this.classCount,
      refCount: data.refCount.present ? data.refCount.value : this.refCount,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexedArchiveRow(')
          ..write('sha256: $sha256, ')
          ..write('classCount: $classCount, ')
          ..write('refCount: $refCount, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sha256, classCount, refCount, indexedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexedArchiveRow &&
          other.sha256 == this.sha256 &&
          other.classCount == this.classCount &&
          other.refCount == this.refCount &&
          other.indexedAt == this.indexedAt);
}

class IndexedArchivesCompanion extends UpdateCompanion<IndexedArchiveRow> {
  final Value<String> sha256;
  final Value<int> classCount;
  final Value<int> refCount;
  final Value<DateTime> indexedAt;
  final Value<int> rowid;
  const IndexedArchivesCompanion({
    this.sha256 = const Value.absent(),
    this.classCount = const Value.absent(),
    this.refCount = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexedArchivesCompanion.insert({
    required String sha256,
    required int classCount,
    required int refCount,
    required DateTime indexedAt,
    this.rowid = const Value.absent(),
  }) : sha256 = Value(sha256),
       classCount = Value(classCount),
       refCount = Value(refCount),
       indexedAt = Value(indexedAt);
  static Insertable<IndexedArchiveRow> custom({
    Expression<String>? sha256,
    Expression<int>? classCount,
    Expression<int>? refCount,
    Expression<DateTime>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sha256 != null) 'sha256': sha256,
      if (classCount != null) 'class_count': classCount,
      if (refCount != null) 'ref_count': refCount,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexedArchivesCompanion copyWith({
    Value<String>? sha256,
    Value<int>? classCount,
    Value<int>? refCount,
    Value<DateTime>? indexedAt,
    Value<int>? rowid,
  }) {
    return IndexedArchivesCompanion(
      sha256: sha256 ?? this.sha256,
      classCount: classCount ?? this.classCount,
      refCount: refCount ?? this.refCount,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (classCount.present) {
      map['class_count'] = Variable<int>(classCount.value);
    }
    if (refCount.present) {
      map['ref_count'] = Variable<int>(refCount.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<DateTime>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexedArchivesCompanion(')
          ..write('sha256: $sha256, ')
          ..write('classCount: $classCount, ')
          ..write('refCount: $refCount, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $XrefNamesTable extends XrefNames with TableInfo<$XrefNamesTable, XrefNameRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefNamesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _platformMeta = const VerificationMeta('platform');
  @override
  late final GeneratedColumn<bool> platform = GeneratedColumn<bool>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("platform" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, platform];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_names';
  @override
  VerificationContext validateIntegrity(Insertable<XrefNameRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(_platformMeta, platform.isAcceptableOrUnknown(data['platform']!, _platformMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  XrefNameRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefNameRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      platform: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}platform'])!,
    );
  }

  @override
  $XrefNamesTable createAlias(String alias) {
    return $XrefNamesTable(attachedDatabase, alias);
  }
}

class XrefNameRow extends DataClass implements Insertable<XrefNameRow> {
  final int id;
  final String name;

  /// A class of the Java platform (JDK package), never reported as unresolved.
  final bool platform;
  const XrefNameRow({required this.id, required this.name, required this.platform});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['platform'] = Variable<bool>(platform);
    return map;
  }

  XrefNamesCompanion toCompanion(bool nullToAbsent) {
    return XrefNamesCompanion(id: Value(id), name: Value(name), platform: Value(platform));
  }

  factory XrefNameRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefNameRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      platform: serializer.fromJson<bool>(json['platform']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'platform': serializer.toJson<bool>(platform),
    };
  }

  XrefNameRow copyWith({int? id, String? name, bool? platform}) =>
      XrefNameRow(id: id ?? this.id, name: name ?? this.name, platform: platform ?? this.platform);
  XrefNameRow copyWithCompanion(XrefNamesCompanion data) {
    return XrefNameRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      platform: data.platform.present ? data.platform.value : this.platform,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefNameRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('platform: $platform')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, platform);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefNameRow && other.id == this.id && other.name == this.name && other.platform == this.platform);
}

class XrefNamesCompanion extends UpdateCompanion<XrefNameRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<bool> platform;
  const XrefNamesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.platform = const Value.absent(),
  });
  XrefNamesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.platform = const Value.absent(),
  }) : name = Value(name);
  static Insertable<XrefNameRow> custom({Expression<int>? id, Expression<String>? name, Expression<bool>? platform}) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (platform != null) 'platform': platform,
    });
  }

  XrefNamesCompanion copyWith({Value<int>? id, Value<String>? name, Value<bool>? platform}) {
    return XrefNamesCompanion(id: id ?? this.id, name: name ?? this.name, platform: platform ?? this.platform);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (platform.present) {
      map['platform'] = Variable<bool>(platform.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefNamesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('platform: $platform')
          ..write(')'))
        .toString();
  }
}

class $XrefClassesTable extends XrefClasses with TableInfo<$XrefClassesTable, XrefClassRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefClassesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES indexed_archives (sha256) ON DELETE CASCADE'),
  );
  static const VerificationMeta _entryNameMeta = const VerificationMeta('entryName');
  @override
  late final GeneratedColumn<String> entryName = GeneratedColumn<String>(
    'entry_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameIdMeta = const VerificationMeta('nameId');
  @override
  late final GeneratedColumn<int> nameId = GeneratedColumn<int>(
    'name_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accessFlagsMeta = const VerificationMeta('accessFlags');
  @override
  late final GeneratedColumn<int> accessFlags = GeneratedColumn<int>(
    'access_flags',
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
  @override
  List<GeneratedColumn> get $columns => [id, archiveSha256, entryName, nameId, accessFlags, major];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_classes';
  @override
  VerificationContext validateIntegrity(Insertable<XrefClassRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_archiveSha256Meta);
    }
    if (data.containsKey('entry_name')) {
      context.handle(_entryNameMeta, entryName.isAcceptableOrUnknown(data['entry_name']!, _entryNameMeta));
    } else if (isInserting) {
      context.missing(_entryNameMeta);
    }
    if (data.containsKey('name_id')) {
      context.handle(_nameIdMeta, nameId.isAcceptableOrUnknown(data['name_id']!, _nameIdMeta));
    } else if (isInserting) {
      context.missing(_nameIdMeta);
    }
    if (data.containsKey('access_flags')) {
      context.handle(_accessFlagsMeta, accessFlags.isAcceptableOrUnknown(data['access_flags']!, _accessFlagsMeta));
    } else if (isInserting) {
      context.missing(_accessFlagsMeta);
    }
    if (data.containsKey('major')) {
      context.handle(_majorMeta, major.isAcceptableOrUnknown(data['major']!, _majorMeta));
    } else if (isInserting) {
      context.missing(_majorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  XrefClassRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefClassRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256'])!,
      entryName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entry_name'])!,
      nameId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}name_id'])!,
      accessFlags: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}access_flags'])!,
      major: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}major'])!,
    );
  }

  @override
  $XrefClassesTable createAlias(String alias) {
    return $XrefClassesTable(attachedDatabase, alias);
  }
}

class XrefClassRow extends DataClass implements Insertable<XrefClassRow> {
  final int id;
  final String archiveSha256;
  final String entryName;

  /// [XrefNames] id of the internal class name.
  final int nameId;
  final int accessFlags;
  final int major;
  const XrefClassRow({
    required this.id,
    required this.archiveSha256,
    required this.entryName,
    required this.nameId,
    required this.accessFlags,
    required this.major,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['archive_sha256'] = Variable<String>(archiveSha256);
    map['entry_name'] = Variable<String>(entryName);
    map['name_id'] = Variable<int>(nameId);
    map['access_flags'] = Variable<int>(accessFlags);
    map['major'] = Variable<int>(major);
    return map;
  }

  XrefClassesCompanion toCompanion(bool nullToAbsent) {
    return XrefClassesCompanion(
      id: Value(id),
      archiveSha256: Value(archiveSha256),
      entryName: Value(entryName),
      nameId: Value(nameId),
      accessFlags: Value(accessFlags),
      major: Value(major),
    );
  }

  factory XrefClassRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefClassRow(
      id: serializer.fromJson<int>(json['id']),
      archiveSha256: serializer.fromJson<String>(json['archiveSha256']),
      entryName: serializer.fromJson<String>(json['entryName']),
      nameId: serializer.fromJson<int>(json['nameId']),
      accessFlags: serializer.fromJson<int>(json['accessFlags']),
      major: serializer.fromJson<int>(json['major']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'archiveSha256': serializer.toJson<String>(archiveSha256),
      'entryName': serializer.toJson<String>(entryName),
      'nameId': serializer.toJson<int>(nameId),
      'accessFlags': serializer.toJson<int>(accessFlags),
      'major': serializer.toJson<int>(major),
    };
  }

  XrefClassRow copyWith({
    int? id,
    String? archiveSha256,
    String? entryName,
    int? nameId,
    int? accessFlags,
    int? major,
  }) => XrefClassRow(
    id: id ?? this.id,
    archiveSha256: archiveSha256 ?? this.archiveSha256,
    entryName: entryName ?? this.entryName,
    nameId: nameId ?? this.nameId,
    accessFlags: accessFlags ?? this.accessFlags,
    major: major ?? this.major,
  );
  XrefClassRow copyWithCompanion(XrefClassesCompanion data) {
    return XrefClassRow(
      id: data.id.present ? data.id.value : this.id,
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
      entryName: data.entryName.present ? data.entryName.value : this.entryName,
      nameId: data.nameId.present ? data.nameId.value : this.nameId,
      accessFlags: data.accessFlags.present ? data.accessFlags.value : this.accessFlags,
      major: data.major.present ? data.major.value : this.major,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefClassRow(')
          ..write('id: $id, ')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('nameId: $nameId, ')
          ..write('accessFlags: $accessFlags, ')
          ..write('major: $major')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, archiveSha256, entryName, nameId, accessFlags, major);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefClassRow &&
          other.id == this.id &&
          other.archiveSha256 == this.archiveSha256 &&
          other.entryName == this.entryName &&
          other.nameId == this.nameId &&
          other.accessFlags == this.accessFlags &&
          other.major == this.major);
}

class XrefClassesCompanion extends UpdateCompanion<XrefClassRow> {
  final Value<int> id;
  final Value<String> archiveSha256;
  final Value<String> entryName;
  final Value<int> nameId;
  final Value<int> accessFlags;
  final Value<int> major;
  const XrefClassesCompanion({
    this.id = const Value.absent(),
    this.archiveSha256 = const Value.absent(),
    this.entryName = const Value.absent(),
    this.nameId = const Value.absent(),
    this.accessFlags = const Value.absent(),
    this.major = const Value.absent(),
  });
  XrefClassesCompanion.insert({
    this.id = const Value.absent(),
    required String archiveSha256,
    required String entryName,
    required int nameId,
    required int accessFlags,
    required int major,
  }) : archiveSha256 = Value(archiveSha256),
       entryName = Value(entryName),
       nameId = Value(nameId),
       accessFlags = Value(accessFlags),
       major = Value(major);
  static Insertable<XrefClassRow> custom({
    Expression<int>? id,
    Expression<String>? archiveSha256,
    Expression<String>? entryName,
    Expression<int>? nameId,
    Expression<int>? accessFlags,
    Expression<int>? major,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
      if (entryName != null) 'entry_name': entryName,
      if (nameId != null) 'name_id': nameId,
      if (accessFlags != null) 'access_flags': accessFlags,
      if (major != null) 'major': major,
    });
  }

  XrefClassesCompanion copyWith({
    Value<int>? id,
    Value<String>? archiveSha256,
    Value<String>? entryName,
    Value<int>? nameId,
    Value<int>? accessFlags,
    Value<int>? major,
  }) {
    return XrefClassesCompanion(
      id: id ?? this.id,
      archiveSha256: archiveSha256 ?? this.archiveSha256,
      entryName: entryName ?? this.entryName,
      nameId: nameId ?? this.nameId,
      accessFlags: accessFlags ?? this.accessFlags,
      major: major ?? this.major,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
    }
    if (entryName.present) {
      map['entry_name'] = Variable<String>(entryName.value);
    }
    if (nameId.present) {
      map['name_id'] = Variable<int>(nameId.value);
    }
    if (accessFlags.present) {
      map['access_flags'] = Variable<int>(accessFlags.value);
    }
    if (major.present) {
      map['major'] = Variable<int>(major.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefClassesCompanion(')
          ..write('id: $id, ')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('nameId: $nameId, ')
          ..write('accessFlags: $accessFlags, ')
          ..write('major: $major')
          ..write(')'))
        .toString();
  }
}

class $XrefRefsTable extends XrefRefs with TableInfo<$XrefRefsTable, XrefRefRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefRefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _classIdMeta = const VerificationMeta('classId');
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
    'class_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES xref_classes (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<int> kind = GeneratedColumn<int>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta('ownerId');
  @override
  late final GeneratedColumn<int> ownerId = GeneratedColumn<int>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameIdMeta = const VerificationMeta('nameId');
  @override
  late final GeneratedColumn<int> nameId = GeneratedColumn<int>(
    'name_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptorIdMeta = const VerificationMeta('descriptorId');
  @override
  late final GeneratedColumn<int> descriptorId = GeneratedColumn<int>(
    'descriptor_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _useCountMeta = const VerificationMeta('useCount');
  @override
  late final GeneratedColumn<int> useCount = GeneratedColumn<int>(
    'use_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _flagsMeta = const VerificationMeta('flags');
  @override
  late final GeneratedColumn<int> flags = GeneratedColumn<int>(
    'flags',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [classId, kind, ownerId, nameId, descriptorId, useCount, flags];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_refs';
  @override
  VerificationContext validateIntegrity(Insertable<XrefRefRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('class_id')) {
      context.handle(_classIdMeta, classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta));
    } else if (isInserting) {
      context.missing(_classIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(_ownerIdMeta, ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta));
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('name_id')) {
      context.handle(_nameIdMeta, nameId.isAcceptableOrUnknown(data['name_id']!, _nameIdMeta));
    } else if (isInserting) {
      context.missing(_nameIdMeta);
    }
    if (data.containsKey('descriptor_id')) {
      context.handle(_descriptorIdMeta, descriptorId.isAcceptableOrUnknown(data['descriptor_id']!, _descriptorIdMeta));
    } else if (isInserting) {
      context.missing(_descriptorIdMeta);
    }
    if (data.containsKey('use_count')) {
      context.handle(_useCountMeta, useCount.isAcceptableOrUnknown(data['use_count']!, _useCountMeta));
    }
    if (data.containsKey('flags')) {
      context.handle(_flagsMeta, flags.isAcceptableOrUnknown(data['flags']!, _flagsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  XrefRefRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefRefRow(
      classId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}class_id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}kind'])!,
      ownerId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}owner_id'])!,
      nameId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}name_id'])!,
      descriptorId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}descriptor_id'])!,
      useCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}use_count'])!,
      flags: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}flags'])!,
    );
  }

  @override
  $XrefRefsTable createAlias(String alias) {
    return $XrefRefsTable(attachedDatabase, alias);
  }
}

class XrefRefRow extends DataClass implements Insertable<XrefRefRow> {
  final int classId;
  final int kind;
  final int ownerId;
  final int nameId;
  final int descriptorId;

  /// How often the class's bytecode uses the member (instructions + method-reference sites); 1 for class refs.
  final int useCount;

  /// For class references (kinds 0 and 3): how the class names the target, bits of `XrefService.flag*`
  /// (inheritance, annotation, type use, generic signature, reflection string); 0 when only members are used.
  final int flags;
  const XrefRefRow({
    required this.classId,
    required this.kind,
    required this.ownerId,
    required this.nameId,
    required this.descriptorId,
    required this.useCount,
    required this.flags,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['class_id'] = Variable<int>(classId);
    map['kind'] = Variable<int>(kind);
    map['owner_id'] = Variable<int>(ownerId);
    map['name_id'] = Variable<int>(nameId);
    map['descriptor_id'] = Variable<int>(descriptorId);
    map['use_count'] = Variable<int>(useCount);
    map['flags'] = Variable<int>(flags);
    return map;
  }

  XrefRefsCompanion toCompanion(bool nullToAbsent) {
    return XrefRefsCompanion(
      classId: Value(classId),
      kind: Value(kind),
      ownerId: Value(ownerId),
      nameId: Value(nameId),
      descriptorId: Value(descriptorId),
      useCount: Value(useCount),
      flags: Value(flags),
    );
  }

  factory XrefRefRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefRefRow(
      classId: serializer.fromJson<int>(json['classId']),
      kind: serializer.fromJson<int>(json['kind']),
      ownerId: serializer.fromJson<int>(json['ownerId']),
      nameId: serializer.fromJson<int>(json['nameId']),
      descriptorId: serializer.fromJson<int>(json['descriptorId']),
      useCount: serializer.fromJson<int>(json['useCount']),
      flags: serializer.fromJson<int>(json['flags']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'classId': serializer.toJson<int>(classId),
      'kind': serializer.toJson<int>(kind),
      'ownerId': serializer.toJson<int>(ownerId),
      'nameId': serializer.toJson<int>(nameId),
      'descriptorId': serializer.toJson<int>(descriptorId),
      'useCount': serializer.toJson<int>(useCount),
      'flags': serializer.toJson<int>(flags),
    };
  }

  XrefRefRow copyWith({
    int? classId,
    int? kind,
    int? ownerId,
    int? nameId,
    int? descriptorId,
    int? useCount,
    int? flags,
  }) => XrefRefRow(
    classId: classId ?? this.classId,
    kind: kind ?? this.kind,
    ownerId: ownerId ?? this.ownerId,
    nameId: nameId ?? this.nameId,
    descriptorId: descriptorId ?? this.descriptorId,
    useCount: useCount ?? this.useCount,
    flags: flags ?? this.flags,
  );
  XrefRefRow copyWithCompanion(XrefRefsCompanion data) {
    return XrefRefRow(
      classId: data.classId.present ? data.classId.value : this.classId,
      kind: data.kind.present ? data.kind.value : this.kind,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      nameId: data.nameId.present ? data.nameId.value : this.nameId,
      descriptorId: data.descriptorId.present ? data.descriptorId.value : this.descriptorId,
      useCount: data.useCount.present ? data.useCount.value : this.useCount,
      flags: data.flags.present ? data.flags.value : this.flags,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefRefRow(')
          ..write('classId: $classId, ')
          ..write('kind: $kind, ')
          ..write('ownerId: $ownerId, ')
          ..write('nameId: $nameId, ')
          ..write('descriptorId: $descriptorId, ')
          ..write('useCount: $useCount, ')
          ..write('flags: $flags')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(classId, kind, ownerId, nameId, descriptorId, useCount, flags);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefRefRow &&
          other.classId == this.classId &&
          other.kind == this.kind &&
          other.ownerId == this.ownerId &&
          other.nameId == this.nameId &&
          other.descriptorId == this.descriptorId &&
          other.useCount == this.useCount &&
          other.flags == this.flags);
}

class XrefRefsCompanion extends UpdateCompanion<XrefRefRow> {
  final Value<int> classId;
  final Value<int> kind;
  final Value<int> ownerId;
  final Value<int> nameId;
  final Value<int> descriptorId;
  final Value<int> useCount;
  final Value<int> flags;
  final Value<int> rowid;
  const XrefRefsCompanion({
    this.classId = const Value.absent(),
    this.kind = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.nameId = const Value.absent(),
    this.descriptorId = const Value.absent(),
    this.useCount = const Value.absent(),
    this.flags = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  XrefRefsCompanion.insert({
    required int classId,
    required int kind,
    required int ownerId,
    required int nameId,
    required int descriptorId,
    this.useCount = const Value.absent(),
    this.flags = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : classId = Value(classId),
       kind = Value(kind),
       ownerId = Value(ownerId),
       nameId = Value(nameId),
       descriptorId = Value(descriptorId);
  static Insertable<XrefRefRow> custom({
    Expression<int>? classId,
    Expression<int>? kind,
    Expression<int>? ownerId,
    Expression<int>? nameId,
    Expression<int>? descriptorId,
    Expression<int>? useCount,
    Expression<int>? flags,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (classId != null) 'class_id': classId,
      if (kind != null) 'kind': kind,
      if (ownerId != null) 'owner_id': ownerId,
      if (nameId != null) 'name_id': nameId,
      if (descriptorId != null) 'descriptor_id': descriptorId,
      if (useCount != null) 'use_count': useCount,
      if (flags != null) 'flags': flags,
      if (rowid != null) 'rowid': rowid,
    });
  }

  XrefRefsCompanion copyWith({
    Value<int>? classId,
    Value<int>? kind,
    Value<int>? ownerId,
    Value<int>? nameId,
    Value<int>? descriptorId,
    Value<int>? useCount,
    Value<int>? flags,
    Value<int>? rowid,
  }) {
    return XrefRefsCompanion(
      classId: classId ?? this.classId,
      kind: kind ?? this.kind,
      ownerId: ownerId ?? this.ownerId,
      nameId: nameId ?? this.nameId,
      descriptorId: descriptorId ?? this.descriptorId,
      useCount: useCount ?? this.useCount,
      flags: flags ?? this.flags,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(kind.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<int>(ownerId.value);
    }
    if (nameId.present) {
      map['name_id'] = Variable<int>(nameId.value);
    }
    if (descriptorId.present) {
      map['descriptor_id'] = Variable<int>(descriptorId.value);
    }
    if (useCount.present) {
      map['use_count'] = Variable<int>(useCount.value);
    }
    if (flags.present) {
      map['flags'] = Variable<int>(flags.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefRefsCompanion(')
          ..write('classId: $classId, ')
          ..write('kind: $kind, ')
          ..write('ownerId: $ownerId, ')
          ..write('nameId: $nameId, ')
          ..write('descriptorId: $descriptorId, ')
          ..write('useCount: $useCount, ')
          ..write('flags: $flags, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $XrefConfigLinksTable extends XrefConfigLinks with TableInfo<$XrefConfigLinksTable, XrefConfigLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefConfigLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES indexed_archives (sha256) ON DELETE CASCADE'),
  );
  static const VerificationMeta _entryNameMeta = const VerificationMeta('entryName');
  @override
  late final GeneratedColumn<String> entryName = GeneratedColumn<String>(
    'entry_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineMeta = const VerificationMeta('line');
  @override
  late final GeneratedColumn<int> line = GeneratedColumn<int>(
    'line',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromNameIdMeta = const VerificationMeta('fromNameId');
  @override
  late final GeneratedColumn<int> fromNameId = GeneratedColumn<int>(
    'from_name_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toNameIdMeta = const VerificationMeta('toNameId');
  @override
  late final GeneratedColumn<int> toNameId = GeneratedColumn<int>(
    'to_name_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [archiveSha256, entryName, line, fromNameId, toNameId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_config_links';
  @override
  VerificationContext validateIntegrity(Insertable<XrefConfigLinkRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_archiveSha256Meta);
    }
    if (data.containsKey('entry_name')) {
      context.handle(_entryNameMeta, entryName.isAcceptableOrUnknown(data['entry_name']!, _entryNameMeta));
    } else if (isInserting) {
      context.missing(_entryNameMeta);
    }
    if (data.containsKey('line')) {
      context.handle(_lineMeta, line.isAcceptableOrUnknown(data['line']!, _lineMeta));
    } else if (isInserting) {
      context.missing(_lineMeta);
    }
    if (data.containsKey('from_name_id')) {
      context.handle(_fromNameIdMeta, fromNameId.isAcceptableOrUnknown(data['from_name_id']!, _fromNameIdMeta));
    } else if (isInserting) {
      context.missing(_fromNameIdMeta);
    }
    if (data.containsKey('to_name_id')) {
      context.handle(_toNameIdMeta, toNameId.isAcceptableOrUnknown(data['to_name_id']!, _toNameIdMeta));
    } else if (isInserting) {
      context.missing(_toNameIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  XrefConfigLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefConfigLinkRow(
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256'])!,
      entryName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entry_name'])!,
      line: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}line'])!,
      fromNameId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}from_name_id'])!,
      toNameId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}to_name_id'])!,
    );
  }

  @override
  $XrefConfigLinksTable createAlias(String alias) {
    return $XrefConfigLinksTable(attachedDatabase, alias);
  }
}

class XrefConfigLinkRow extends DataClass implements Insertable<XrefConfigLinkRow> {
  final String archiveSha256;
  final String entryName;

  /// 1-based line of the file that makes the link.
  final int line;
  final int fromNameId;
  final int toNameId;
  const XrefConfigLinkRow({
    required this.archiveSha256,
    required this.entryName,
    required this.line,
    required this.fromNameId,
    required this.toNameId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['archive_sha256'] = Variable<String>(archiveSha256);
    map['entry_name'] = Variable<String>(entryName);
    map['line'] = Variable<int>(line);
    map['from_name_id'] = Variable<int>(fromNameId);
    map['to_name_id'] = Variable<int>(toNameId);
    return map;
  }

  XrefConfigLinksCompanion toCompanion(bool nullToAbsent) {
    return XrefConfigLinksCompanion(
      archiveSha256: Value(archiveSha256),
      entryName: Value(entryName),
      line: Value(line),
      fromNameId: Value(fromNameId),
      toNameId: Value(toNameId),
    );
  }

  factory XrefConfigLinkRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefConfigLinkRow(
      archiveSha256: serializer.fromJson<String>(json['archiveSha256']),
      entryName: serializer.fromJson<String>(json['entryName']),
      line: serializer.fromJson<int>(json['line']),
      fromNameId: serializer.fromJson<int>(json['fromNameId']),
      toNameId: serializer.fromJson<int>(json['toNameId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'archiveSha256': serializer.toJson<String>(archiveSha256),
      'entryName': serializer.toJson<String>(entryName),
      'line': serializer.toJson<int>(line),
      'fromNameId': serializer.toJson<int>(fromNameId),
      'toNameId': serializer.toJson<int>(toNameId),
    };
  }

  XrefConfigLinkRow copyWith({String? archiveSha256, String? entryName, int? line, int? fromNameId, int? toNameId}) =>
      XrefConfigLinkRow(
        archiveSha256: archiveSha256 ?? this.archiveSha256,
        entryName: entryName ?? this.entryName,
        line: line ?? this.line,
        fromNameId: fromNameId ?? this.fromNameId,
        toNameId: toNameId ?? this.toNameId,
      );
  XrefConfigLinkRow copyWithCompanion(XrefConfigLinksCompanion data) {
    return XrefConfigLinkRow(
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
      entryName: data.entryName.present ? data.entryName.value : this.entryName,
      line: data.line.present ? data.line.value : this.line,
      fromNameId: data.fromNameId.present ? data.fromNameId.value : this.fromNameId,
      toNameId: data.toNameId.present ? data.toNameId.value : this.toNameId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefConfigLinkRow(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('line: $line, ')
          ..write('fromNameId: $fromNameId, ')
          ..write('toNameId: $toNameId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(archiveSha256, entryName, line, fromNameId, toNameId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefConfigLinkRow &&
          other.archiveSha256 == this.archiveSha256 &&
          other.entryName == this.entryName &&
          other.line == this.line &&
          other.fromNameId == this.fromNameId &&
          other.toNameId == this.toNameId);
}

class XrefConfigLinksCompanion extends UpdateCompanion<XrefConfigLinkRow> {
  final Value<String> archiveSha256;
  final Value<String> entryName;
  final Value<int> line;
  final Value<int> fromNameId;
  final Value<int> toNameId;
  final Value<int> rowid;
  const XrefConfigLinksCompanion({
    this.archiveSha256 = const Value.absent(),
    this.entryName = const Value.absent(),
    this.line = const Value.absent(),
    this.fromNameId = const Value.absent(),
    this.toNameId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  XrefConfigLinksCompanion.insert({
    required String archiveSha256,
    required String entryName,
    required int line,
    required int fromNameId,
    required int toNameId,
    this.rowid = const Value.absent(),
  }) : archiveSha256 = Value(archiveSha256),
       entryName = Value(entryName),
       line = Value(line),
       fromNameId = Value(fromNameId),
       toNameId = Value(toNameId);
  static Insertable<XrefConfigLinkRow> custom({
    Expression<String>? archiveSha256,
    Expression<String>? entryName,
    Expression<int>? line,
    Expression<int>? fromNameId,
    Expression<int>? toNameId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
      if (entryName != null) 'entry_name': entryName,
      if (line != null) 'line': line,
      if (fromNameId != null) 'from_name_id': fromNameId,
      if (toNameId != null) 'to_name_id': toNameId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  XrefConfigLinksCompanion copyWith({
    Value<String>? archiveSha256,
    Value<String>? entryName,
    Value<int>? line,
    Value<int>? fromNameId,
    Value<int>? toNameId,
    Value<int>? rowid,
  }) {
    return XrefConfigLinksCompanion(
      archiveSha256: archiveSha256 ?? this.archiveSha256,
      entryName: entryName ?? this.entryName,
      line: line ?? this.line,
      fromNameId: fromNameId ?? this.fromNameId,
      toNameId: toNameId ?? this.toNameId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
    }
    if (entryName.present) {
      map['entry_name'] = Variable<String>(entryName.value);
    }
    if (line.present) {
      map['line'] = Variable<int>(line.value);
    }
    if (fromNameId.present) {
      map['from_name_id'] = Variable<int>(fromNameId.value);
    }
    if (toNameId.present) {
      map['to_name_id'] = Variable<int>(toNameId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefConfigLinksCompanion(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('entryName: $entryName, ')
          ..write('line: $line, ')
          ..write('fromNameId: $fromNameId, ')
          ..write('toNameId: $toNameId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $XrefArchiveDepsTable extends XrefArchiveDeps with TableInfo<$XrefArchiveDepsTable, XrefArchiveDepRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefArchiveDepsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fromSha256Meta = const VerificationMeta('fromSha256');
  @override
  late final GeneratedColumn<String> fromSha256 = GeneratedColumn<String>(
    'from_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toSha256Meta = const VerificationMeta('toSha256');
  @override
  late final GeneratedColumn<String> toSha256 = GeneratedColumn<String>(
    'to_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refCountMeta = const VerificationMeta('refCount');
  @override
  late final GeneratedColumn<int> refCount = GeneratedColumn<int>(
    'ref_count',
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
  @override
  List<GeneratedColumn> get $columns => [fromSha256, toSha256, refCount, classCount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_archive_deps';
  @override
  VerificationContext validateIntegrity(Insertable<XrefArchiveDepRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('from_sha256')) {
      context.handle(_fromSha256Meta, fromSha256.isAcceptableOrUnknown(data['from_sha256']!, _fromSha256Meta));
    } else if (isInserting) {
      context.missing(_fromSha256Meta);
    }
    if (data.containsKey('to_sha256')) {
      context.handle(_toSha256Meta, toSha256.isAcceptableOrUnknown(data['to_sha256']!, _toSha256Meta));
    } else if (isInserting) {
      context.missing(_toSha256Meta);
    }
    if (data.containsKey('ref_count')) {
      context.handle(_refCountMeta, refCount.isAcceptableOrUnknown(data['ref_count']!, _refCountMeta));
    } else if (isInserting) {
      context.missing(_refCountMeta);
    }
    if (data.containsKey('class_count')) {
      context.handle(_classCountMeta, classCount.isAcceptableOrUnknown(data['class_count']!, _classCountMeta));
    } else if (isInserting) {
      context.missing(_classCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fromSha256, toSha256};
  @override
  XrefArchiveDepRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefArchiveDepRow(
      fromSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}from_sha256'])!,
      toSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}to_sha256'])!,
      refCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ref_count'])!,
      classCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}class_count'])!,
    );
  }

  @override
  $XrefArchiveDepsTable createAlias(String alias) {
    return $XrefArchiveDepsTable(attachedDatabase, alias);
  }
}

class XrefArchiveDepRow extends DataClass implements Insertable<XrefArchiveDepRow> {
  final String fromSha256;
  final String toSha256;

  /// References from [fromSha256] to classes defined in [toSha256], and how many distinct classes.
  final int refCount;
  final int classCount;
  const XrefArchiveDepRow({
    required this.fromSha256,
    required this.toSha256,
    required this.refCount,
    required this.classCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['from_sha256'] = Variable<String>(fromSha256);
    map['to_sha256'] = Variable<String>(toSha256);
    map['ref_count'] = Variable<int>(refCount);
    map['class_count'] = Variable<int>(classCount);
    return map;
  }

  XrefArchiveDepsCompanion toCompanion(bool nullToAbsent) {
    return XrefArchiveDepsCompanion(
      fromSha256: Value(fromSha256),
      toSha256: Value(toSha256),
      refCount: Value(refCount),
      classCount: Value(classCount),
    );
  }

  factory XrefArchiveDepRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefArchiveDepRow(
      fromSha256: serializer.fromJson<String>(json['fromSha256']),
      toSha256: serializer.fromJson<String>(json['toSha256']),
      refCount: serializer.fromJson<int>(json['refCount']),
      classCount: serializer.fromJson<int>(json['classCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fromSha256': serializer.toJson<String>(fromSha256),
      'toSha256': serializer.toJson<String>(toSha256),
      'refCount': serializer.toJson<int>(refCount),
      'classCount': serializer.toJson<int>(classCount),
    };
  }

  XrefArchiveDepRow copyWith({String? fromSha256, String? toSha256, int? refCount, int? classCount}) =>
      XrefArchiveDepRow(
        fromSha256: fromSha256 ?? this.fromSha256,
        toSha256: toSha256 ?? this.toSha256,
        refCount: refCount ?? this.refCount,
        classCount: classCount ?? this.classCount,
      );
  XrefArchiveDepRow copyWithCompanion(XrefArchiveDepsCompanion data) {
    return XrefArchiveDepRow(
      fromSha256: data.fromSha256.present ? data.fromSha256.value : this.fromSha256,
      toSha256: data.toSha256.present ? data.toSha256.value : this.toSha256,
      refCount: data.refCount.present ? data.refCount.value : this.refCount,
      classCount: data.classCount.present ? data.classCount.value : this.classCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefArchiveDepRow(')
          ..write('fromSha256: $fromSha256, ')
          ..write('toSha256: $toSha256, ')
          ..write('refCount: $refCount, ')
          ..write('classCount: $classCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(fromSha256, toSha256, refCount, classCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefArchiveDepRow &&
          other.fromSha256 == this.fromSha256 &&
          other.toSha256 == this.toSha256 &&
          other.refCount == this.refCount &&
          other.classCount == this.classCount);
}

class XrefArchiveDepsCompanion extends UpdateCompanion<XrefArchiveDepRow> {
  final Value<String> fromSha256;
  final Value<String> toSha256;
  final Value<int> refCount;
  final Value<int> classCount;
  final Value<int> rowid;
  const XrefArchiveDepsCompanion({
    this.fromSha256 = const Value.absent(),
    this.toSha256 = const Value.absent(),
    this.refCount = const Value.absent(),
    this.classCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  XrefArchiveDepsCompanion.insert({
    required String fromSha256,
    required String toSha256,
    required int refCount,
    required int classCount,
    this.rowid = const Value.absent(),
  }) : fromSha256 = Value(fromSha256),
       toSha256 = Value(toSha256),
       refCount = Value(refCount),
       classCount = Value(classCount);
  static Insertable<XrefArchiveDepRow> custom({
    Expression<String>? fromSha256,
    Expression<String>? toSha256,
    Expression<int>? refCount,
    Expression<int>? classCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fromSha256 != null) 'from_sha256': fromSha256,
      if (toSha256 != null) 'to_sha256': toSha256,
      if (refCount != null) 'ref_count': refCount,
      if (classCount != null) 'class_count': classCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  XrefArchiveDepsCompanion copyWith({
    Value<String>? fromSha256,
    Value<String>? toSha256,
    Value<int>? refCount,
    Value<int>? classCount,
    Value<int>? rowid,
  }) {
    return XrefArchiveDepsCompanion(
      fromSha256: fromSha256 ?? this.fromSha256,
      toSha256: toSha256 ?? this.toSha256,
      refCount: refCount ?? this.refCount,
      classCount: classCount ?? this.classCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fromSha256.present) {
      map['from_sha256'] = Variable<String>(fromSha256.value);
    }
    if (toSha256.present) {
      map['to_sha256'] = Variable<String>(toSha256.value);
    }
    if (refCount.present) {
      map['ref_count'] = Variable<int>(refCount.value);
    }
    if (classCount.present) {
      map['class_count'] = Variable<int>(classCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefArchiveDepsCompanion(')
          ..write('fromSha256: $fromSha256, ')
          ..write('toSha256: $toSha256, ')
          ..write('refCount: $refCount, ')
          ..write('classCount: $classCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $XrefUnresolvedTable extends XrefUnresolved with TableInfo<$XrefUnresolvedTable, XrefUnresolvedRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XrefUnresolvedTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _archiveSha256Meta = const VerificationMeta('archiveSha256');
  @override
  late final GeneratedColumn<String> archiveSha256 = GeneratedColumn<String>(
    'archive_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameIdMeta = const VerificationMeta('nameId');
  @override
  late final GeneratedColumn<int> nameId = GeneratedColumn<int>(
    'name_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refCountMeta = const VerificationMeta('refCount');
  @override
  late final GeneratedColumn<int> refCount = GeneratedColumn<int>(
    'ref_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [archiveSha256, nameId, refCount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xref_unresolved';
  @override
  VerificationContext validateIntegrity(Insertable<XrefUnresolvedRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('archive_sha256')) {
      context.handle(
        _archiveSha256Meta,
        archiveSha256.isAcceptableOrUnknown(data['archive_sha256']!, _archiveSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_archiveSha256Meta);
    }
    if (data.containsKey('name_id')) {
      context.handle(_nameIdMeta, nameId.isAcceptableOrUnknown(data['name_id']!, _nameIdMeta));
    } else if (isInserting) {
      context.missing(_nameIdMeta);
    }
    if (data.containsKey('ref_count')) {
      context.handle(_refCountMeta, refCount.isAcceptableOrUnknown(data['ref_count']!, _refCountMeta));
    } else if (isInserting) {
      context.missing(_refCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {archiveSha256, nameId};
  @override
  XrefUnresolvedRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XrefUnresolvedRow(
      archiveSha256: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}archive_sha256'])!,
      nameId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}name_id'])!,
      refCount: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ref_count'])!,
    );
  }

  @override
  $XrefUnresolvedTable createAlias(String alias) {
    return $XrefUnresolvedTable(attachedDatabase, alias);
  }
}

class XrefUnresolvedRow extends DataClass implements Insertable<XrefUnresolvedRow> {
  final String archiveSha256;
  final int nameId;
  final int refCount;
  const XrefUnresolvedRow({required this.archiveSha256, required this.nameId, required this.refCount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['archive_sha256'] = Variable<String>(archiveSha256);
    map['name_id'] = Variable<int>(nameId);
    map['ref_count'] = Variable<int>(refCount);
    return map;
  }

  XrefUnresolvedCompanion toCompanion(bool nullToAbsent) {
    return XrefUnresolvedCompanion(
      archiveSha256: Value(archiveSha256),
      nameId: Value(nameId),
      refCount: Value(refCount),
    );
  }

  factory XrefUnresolvedRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XrefUnresolvedRow(
      archiveSha256: serializer.fromJson<String>(json['archiveSha256']),
      nameId: serializer.fromJson<int>(json['nameId']),
      refCount: serializer.fromJson<int>(json['refCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'archiveSha256': serializer.toJson<String>(archiveSha256),
      'nameId': serializer.toJson<int>(nameId),
      'refCount': serializer.toJson<int>(refCount),
    };
  }

  XrefUnresolvedRow copyWith({String? archiveSha256, int? nameId, int? refCount}) => XrefUnresolvedRow(
    archiveSha256: archiveSha256 ?? this.archiveSha256,
    nameId: nameId ?? this.nameId,
    refCount: refCount ?? this.refCount,
  );
  XrefUnresolvedRow copyWithCompanion(XrefUnresolvedCompanion data) {
    return XrefUnresolvedRow(
      archiveSha256: data.archiveSha256.present ? data.archiveSha256.value : this.archiveSha256,
      nameId: data.nameId.present ? data.nameId.value : this.nameId,
      refCount: data.refCount.present ? data.refCount.value : this.refCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XrefUnresolvedRow(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('nameId: $nameId, ')
          ..write('refCount: $refCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(archiveSha256, nameId, refCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XrefUnresolvedRow &&
          other.archiveSha256 == this.archiveSha256 &&
          other.nameId == this.nameId &&
          other.refCount == this.refCount);
}

class XrefUnresolvedCompanion extends UpdateCompanion<XrefUnresolvedRow> {
  final Value<String> archiveSha256;
  final Value<int> nameId;
  final Value<int> refCount;
  final Value<int> rowid;
  const XrefUnresolvedCompanion({
    this.archiveSha256 = const Value.absent(),
    this.nameId = const Value.absent(),
    this.refCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  XrefUnresolvedCompanion.insert({
    required String archiveSha256,
    required int nameId,
    required int refCount,
    this.rowid = const Value.absent(),
  }) : archiveSha256 = Value(archiveSha256),
       nameId = Value(nameId),
       refCount = Value(refCount);
  static Insertable<XrefUnresolvedRow> custom({
    Expression<String>? archiveSha256,
    Expression<int>? nameId,
    Expression<int>? refCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (archiveSha256 != null) 'archive_sha256': archiveSha256,
      if (nameId != null) 'name_id': nameId,
      if (refCount != null) 'ref_count': refCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  XrefUnresolvedCompanion copyWith({
    Value<String>? archiveSha256,
    Value<int>? nameId,
    Value<int>? refCount,
    Value<int>? rowid,
  }) {
    return XrefUnresolvedCompanion(
      archiveSha256: archiveSha256 ?? this.archiveSha256,
      nameId: nameId ?? this.nameId,
      refCount: refCount ?? this.refCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (archiveSha256.present) {
      map['archive_sha256'] = Variable<String>(archiveSha256.value);
    }
    if (nameId.present) {
      map['name_id'] = Variable<int>(nameId.value);
    }
    if (refCount.present) {
      map['ref_count'] = Variable<int>(refCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XrefUnresolvedCompanion(')
          ..write('archiveSha256: $archiveSha256, ')
          ..write('nameId: $nameId, ')
          ..write('refCount: $refCount, ')
          ..write('rowid: $rowid')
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
  late final $ExtractedArchivesTable extractedArchives = $ExtractedArchivesTable(this);
  late final $ExtractedEntriesTable extractedEntries = $ExtractedEntriesTable(this);
  late final $DecompiledClassesTable decompiledClasses = $DecompiledClassesTable(this);
  late final $DecompiledArchivesTable decompiledArchives = $DecompiledArchivesTable(this);
  late final $IndexedArchivesTable indexedArchives = $IndexedArchivesTable(this);
  late final $XrefNamesTable xrefNames = $XrefNamesTable(this);
  late final $XrefClassesTable xrefClasses = $XrefClassesTable(this);
  late final $XrefRefsTable xrefRefs = $XrefRefsTable(this);
  late final $XrefConfigLinksTable xrefConfigLinks = $XrefConfigLinksTable(this);
  late final $XrefArchiveDepsTable xrefArchiveDeps = $XrefArchiveDepsTable(this);
  late final $XrefUnresolvedTable xrefUnresolved = $XrefUnresolvedTable(this);
  late final Index archiveLocationsArchiveId = Index(
    'archive_locations_archive_id',
    'CREATE INDEX archive_locations_archive_id ON archive_locations (archive_id)',
  );
  late final Index extractedEntriesArchiveName = Index(
    'extracted_entries_archive_name',
    'CREATE INDEX extracted_entries_archive_name ON extracted_entries (archive_sha256, name)',
  );
  late final Index xrefClassesArchive = Index(
    'xref_classes_archive',
    'CREATE INDEX xref_classes_archive ON xref_classes (archive_sha256, entry_name)',
  );
  late final Index xrefClassesName = Index(
    'xref_classes_name',
    'CREATE INDEX xref_classes_name ON xref_classes (name_id, archive_sha256)',
  );
  late final Index xrefRefsTarget = Index(
    'xref_refs_target',
    'CREATE INDEX xref_refs_target ON xref_refs (owner_id, kind, name_id, descriptor_id)',
  );
  late final Index xrefRefsClass = Index('xref_refs_class', 'CREATE INDEX xref_refs_class ON xref_refs (class_id)');
  late final Index xrefConfigLinksFrom = Index(
    'xref_config_links_from',
    'CREATE INDEX xref_config_links_from ON xref_config_links (from_name_id)',
  );
  late final Index xrefConfigLinksTo = Index(
    'xref_config_links_to',
    'CREATE INDEX xref_config_links_to ON xref_config_links (to_name_id)',
  );
  late final Index xrefConfigLinksArchive = Index(
    'xref_config_links_archive',
    'CREATE INDEX xref_config_links_archive ON xref_config_links (archive_sha256)',
  );
  late final Index xrefArchiveDepsTo = Index(
    'xref_archive_deps_to',
    'CREATE INDEX xref_archive_deps_to ON xref_archive_deps (to_sha256)',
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
    extractedArchives,
    extractedEntries,
    decompiledClasses,
    decompiledArchives,
    indexedArchives,
    xrefNames,
    xrefClasses,
    xrefRefs,
    xrefConfigLinks,
    xrefArchiveDeps,
    xrefUnresolved,
    archiveLocationsArchiveId,
    extractedEntriesArchiveName,
    xrefClassesArchive,
    xrefClassesName,
    xrefRefsTarget,
    xrefRefsClass,
    xrefConfigLinksFrom,
    xrefConfigLinksTo,
    xrefConfigLinksArchive,
    xrefArchiveDepsTo,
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
    WritePropagation(
      on: TableUpdateQuery.onTableName('extracted_archives', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('extracted_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('indexed_archives', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('xref_classes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('xref_classes', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('xref_refs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('indexed_archives', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('xref_config_links', kind: UpdateKind.delete)],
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
  Value<String?> groupId,
  Value<String?> artifactId,
  Value<String?> version,
  Value<bool> multiRelease,
  Value<bool> signed,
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
  Value<String?> groupId,
  Value<String?> artifactId,
  Value<String?> version,
  Value<bool> multiRelease,
  Value<bool> signed,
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

  ColumnFilters<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get artifactId =>
      $composableBuilder(column: $table.artifactId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get multiRelease =>
      $composableBuilder(column: $table.multiRelease, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get signed =>
      $composableBuilder(column: $table.signed, builder: (column) => ColumnFilters(column));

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

  ColumnOrderings<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get artifactId =>
      $composableBuilder(column: $table.artifactId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get multiRelease =>
      $composableBuilder(column: $table.multiRelease, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get signed =>
      $composableBuilder(column: $table.signed, builder: (column) => ColumnOrderings(column));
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

  GeneratedColumn<String> get groupId => $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get artifactId => $composableBuilder(column: $table.artifactId, builder: (column) => column);

  GeneratedColumn<String> get version => $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get multiRelease =>
      $composableBuilder(column: $table.multiRelease, builder: (column) => column);

  GeneratedColumn<bool> get signed => $composableBuilder(column: $table.signed, builder: (column) => column);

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
                Value<String?> groupId = const Value.absent(),
                Value<String?> artifactId = const Value.absent(),
                Value<String?> version = const Value.absent(),
                Value<bool> multiRelease = const Value.absent(),
                Value<bool> signed = const Value.absent(),
              }) => ArchivesCompanion(
                id: id,
                sha256: sha256,
                size: size,
                kind: kind,
                entryCount: entryCount,
                classCount: classCount,
                minClassMajor: minClassMajor,
                maxClassMajor: maxClassMajor,
                groupId: groupId,
                artifactId: artifactId,
                version: version,
                multiRelease: multiRelease,
                signed: signed,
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
                Value<String?> groupId = const Value.absent(),
                Value<String?> artifactId = const Value.absent(),
                Value<String?> version = const Value.absent(),
                Value<bool> multiRelease = const Value.absent(),
                Value<bool> signed = const Value.absent(),
              }) => ArchivesCompanion.insert(
                id: id,
                sha256: sha256,
                size: size,
                kind: kind,
                entryCount: entryCount,
                classCount: classCount,
                minClassMajor: minClassMajor,
                maxClassMajor: maxClassMajor,
                groupId: groupId,
                artifactId: artifactId,
                version: version,
                multiRelease: multiRelease,
                signed: signed,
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
  Value<String?> archiveSha256,
});
typedef $$FindingsTableUpdateCompanionBuilder = FindingsCompanion Function({
  Value<int> id,
  Value<String> source,
  Value<String> kind,
  Value<String> path,
  Value<String?> detail,
  Value<DateTime> createdAt,
  Value<String?> archiveSha256,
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

  ColumnFilters<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnFilters(column));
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

  ColumnOrderings<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnOrderings(column));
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

  GeneratedColumn<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => column);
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
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String?> detail = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> archiveSha256 = const Value.absent(),
              }) => FindingsCompanion(
                id: id,
                source: source,
                kind: kind,
                path: path,
                detail: detail,
                createdAt: createdAt,
                archiveSha256: archiveSha256,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String source,
                required String kind,
                required String path,
                Value<String?> detail = const Value.absent(),
                required DateTime createdAt,
                Value<String?> archiveSha256 = const Value.absent(),
              }) => FindingsCompanion.insert(
                id: id,
                source: source,
                kind: kind,
                path: path,
                detail: detail,
                createdAt: createdAt,
                archiveSha256: archiveSha256,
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
typedef $$ExtractedArchivesTableCreateCompanionBuilder = ExtractedArchivesCompanion Function({
  required String sha256,
  required int fileCount,
  required int byteCount,
  required int problemCount,
  required DateTime extractedAt,
  Value<int> rowid,
});
typedef $$ExtractedArchivesTableUpdateCompanionBuilder = ExtractedArchivesCompanion Function({
  Value<String> sha256,
  Value<int> fileCount,
  Value<int> byteCount,
  Value<int> problemCount,
  Value<DateTime> extractedAt,
  Value<int> rowid,
});

final class $$ExtractedArchivesTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $ExtractedArchivesTable, ExtractedArchiveRow> {
  $$ExtractedArchivesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ExtractedEntriesTable, List<ExtractedEntryRow>> _extractedEntriesRefsTable(
    _$WorkspaceDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.extractedEntries,
    aliasName: 'extracted_archives__sha256__extracted_entries__archive_sha256',
  );

  $$ExtractedEntriesTableProcessedTableManager get extractedEntriesRefs {
    final manager = $$ExtractedEntriesTableTableManager(
      $_db,
      $_db.extractedEntries,
    ).filter((f) => f.archiveSha256.sha256.sqlEquals($_itemColumn<String>('sha256')!));

    final cache = $_typedResult.readTableOrNull(_extractedEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ExtractedArchivesTableFilterComposer extends Composer<_$WorkspaceDatabase, $ExtractedArchivesTable> {
  $$ExtractedArchivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fileCount =>
      $composableBuilder(column: $table.fileCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get byteCount =>
      $composableBuilder(column: $table.byteCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get problemCount =>
      $composableBuilder(column: $table.problemCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get extractedAt =>
      $composableBuilder(column: $table.extractedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> extractedEntriesRefs(Expression<bool> Function($$ExtractedEntriesTableFilterComposer f) f) {
    final $$ExtractedEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.extractedEntries,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExtractedEntriesTableFilterComposer(
            $db: $db,
            $table: $db.extractedEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExtractedArchivesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $ExtractedArchivesTable> {
  $$ExtractedArchivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fileCount =>
      $composableBuilder(column: $table.fileCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get byteCount =>
      $composableBuilder(column: $table.byteCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get problemCount =>
      $composableBuilder(column: $table.problemCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get extractedAt =>
      $composableBuilder(column: $table.extractedAt, builder: (column) => ColumnOrderings(column));
}

class $$ExtractedArchivesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $ExtractedArchivesTable> {
  $$ExtractedArchivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sha256 => $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get fileCount => $composableBuilder(column: $table.fileCount, builder: (column) => column);

  GeneratedColumn<int> get byteCount => $composableBuilder(column: $table.byteCount, builder: (column) => column);

  GeneratedColumn<int> get problemCount => $composableBuilder(column: $table.problemCount, builder: (column) => column);

  GeneratedColumn<DateTime> get extractedAt =>
      $composableBuilder(column: $table.extractedAt, builder: (column) => column);

  Expression<T> extractedEntriesRefs<T extends Object>(
    Expression<T> Function($$ExtractedEntriesTableAnnotationComposer a) f,
  ) {
    final $$ExtractedEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.extractedEntries,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExtractedEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.extractedEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExtractedArchivesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $ExtractedArchivesTable,
          ExtractedArchiveRow,
          $$ExtractedArchivesTableFilterComposer,
          $$ExtractedArchivesTableOrderingComposer,
          $$ExtractedArchivesTableAnnotationComposer,
          $$ExtractedArchivesTableCreateCompanionBuilder,
          $$ExtractedArchivesTableUpdateCompanionBuilder,
          (ExtractedArchiveRow, $$ExtractedArchivesTableReferences),
          ExtractedArchiveRow,
          PrefetchHooks Function({bool extractedEntriesRefs})
        > {
  $$ExtractedArchivesTableTableManager(_$WorkspaceDatabase db, $ExtractedArchivesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ExtractedArchivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ExtractedArchivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ExtractedArchivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sha256 = const Value.absent(),
                Value<int> fileCount = const Value.absent(),
                Value<int> byteCount = const Value.absent(),
                Value<int> problemCount = const Value.absent(),
                Value<DateTime> extractedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExtractedArchivesCompanion(
                sha256: sha256,
                fileCount: fileCount,
                byteCount: byteCount,
                problemCount: problemCount,
                extractedAt: extractedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sha256,
                required int fileCount,
                required int byteCount,
                required int problemCount,
                required DateTime extractedAt,
                Value<int> rowid = const Value.absent(),
              }) => ExtractedArchivesCompanion.insert(
                sha256: sha256,
                fileCount: fileCount,
                byteCount: byteCount,
                problemCount: problemCount,
                extractedAt: extractedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExtractedArchivesTable, ExtractedArchiveRow>(table),
                  $$ExtractedArchivesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({extractedEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (extractedEntriesRefs) db.extractedEntries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (extractedEntriesRefs)
                    await $_getPrefetchedDataByColumns<
                      ExtractedArchiveRow,
                      $ExtractedArchivesTable,
                      ExtractedEntryRow,
                      $ExtractedEntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ExtractedArchivesTableReferences._extractedEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ExtractedArchivesTableReferences(db, table, p0).extractedEntriesRefs,
                      currentColumn: 'sha256',
                      referencedColumn: 'archive_sha256',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ExtractedArchivesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $ExtractedArchivesTable,
      ExtractedArchiveRow,
      $$ExtractedArchivesTableFilterComposer,
      $$ExtractedArchivesTableOrderingComposer,
      $$ExtractedArchivesTableAnnotationComposer,
      $$ExtractedArchivesTableCreateCompanionBuilder,
      $$ExtractedArchivesTableUpdateCompanionBuilder,
      (ExtractedArchiveRow, $$ExtractedArchivesTableReferences),
      ExtractedArchiveRow,
      PrefetchHooks Function({bool extractedEntriesRefs})
    >;
typedef $$ExtractedEntriesTableCreateCompanionBuilder = ExtractedEntriesCompanion Function({
  Value<int> id,
  required String archiveSha256,
  required String name,
  Value<String?> diskPath,
  required bool isDirectory,
  required int size,
  required int crc32,
  required bool verified,
});
typedef $$ExtractedEntriesTableUpdateCompanionBuilder = ExtractedEntriesCompanion Function({
  Value<int> id,
  Value<String> archiveSha256,
  Value<String> name,
  Value<String?> diskPath,
  Value<bool> isDirectory,
  Value<int> size,
  Value<int> crc32,
  Value<bool> verified,
});

final class $$ExtractedEntriesTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $ExtractedEntriesTable, ExtractedEntryRow> {
  $$ExtractedEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExtractedArchivesTable _archiveSha256Table(_$WorkspaceDatabase db) =>
      db.extractedArchives.createAlias('extracted_entries__archive_sha256__extracted_archives__sha256');

  $$ExtractedArchivesTableProcessedTableManager get archiveSha256 {
    final $_column = $_itemColumn<String>('archive_sha256')!;

    final manager = $$ExtractedArchivesTableTableManager(
      $_db,
      $_db.extractedArchives,
    ).filter((f) => f.sha256.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_archiveSha256Table($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ExtractedEntriesTableFilterComposer extends Composer<_$WorkspaceDatabase, $ExtractedEntriesTable> {
  $$ExtractedEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get diskPath =>
      $composableBuilder(column: $table.diskPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDirectory =>
      $composableBuilder(column: $table.isDirectory, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size => $composableBuilder(column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get crc32 => $composableBuilder(column: $table.crc32, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => ColumnFilters(column));

  $$ExtractedArchivesTableFilterComposer get archiveSha256 {
    final $$ExtractedArchivesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.extractedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExtractedArchivesTableFilterComposer(
            $db: $db,
            $table: $db.extractedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExtractedEntriesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $ExtractedEntriesTable> {
  $$ExtractedEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get diskPath =>
      $composableBuilder(column: $table.diskPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDirectory =>
      $composableBuilder(column: $table.isDirectory, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get crc32 =>
      $composableBuilder(column: $table.crc32, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => ColumnOrderings(column));

  $$ExtractedArchivesTableOrderingComposer get archiveSha256 {
    final $$ExtractedArchivesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.extractedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExtractedArchivesTableOrderingComposer(
            $db: $db,
            $table: $db.extractedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExtractedEntriesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $ExtractedEntriesTable> {
  $$ExtractedEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get diskPath => $composableBuilder(column: $table.diskPath, builder: (column) => column);

  GeneratedColumn<bool> get isDirectory => $composableBuilder(column: $table.isDirectory, builder: (column) => column);

  GeneratedColumn<int> get size => $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<int> get crc32 => $composableBuilder(column: $table.crc32, builder: (column) => column);

  GeneratedColumn<bool> get verified => $composableBuilder(column: $table.verified, builder: (column) => column);

  $$ExtractedArchivesTableAnnotationComposer get archiveSha256 {
    final $$ExtractedArchivesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.extractedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExtractedArchivesTableAnnotationComposer(
            $db: $db,
            $table: $db.extractedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExtractedEntriesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $ExtractedEntriesTable,
          ExtractedEntryRow,
          $$ExtractedEntriesTableFilterComposer,
          $$ExtractedEntriesTableOrderingComposer,
          $$ExtractedEntriesTableAnnotationComposer,
          $$ExtractedEntriesTableCreateCompanionBuilder,
          $$ExtractedEntriesTableUpdateCompanionBuilder,
          (ExtractedEntryRow, $$ExtractedEntriesTableReferences),
          ExtractedEntryRow,
          PrefetchHooks Function({bool archiveSha256})
        > {
  $$ExtractedEntriesTableTableManager(_$WorkspaceDatabase db, $ExtractedEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ExtractedEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ExtractedEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ExtractedEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> archiveSha256 = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> diskPath = const Value.absent(),
                Value<bool> isDirectory = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<int> crc32 = const Value.absent(),
                Value<bool> verified = const Value.absent(),
              }) => ExtractedEntriesCompanion(
                id: id,
                archiveSha256: archiveSha256,
                name: name,
                diskPath: diskPath,
                isDirectory: isDirectory,
                size: size,
                crc32: crc32,
                verified: verified,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String archiveSha256,
                required String name,
                Value<String?> diskPath = const Value.absent(),
                required bool isDirectory,
                required int size,
                required int crc32,
                required bool verified,
              }) => ExtractedEntriesCompanion.insert(
                id: id,
                archiveSha256: archiveSha256,
                name: name,
                diskPath: diskPath,
                isDirectory: isDirectory,
                size: size,
                crc32: crc32,
                verified: verified,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExtractedEntriesTable, ExtractedEntryRow>(table),
                  $$ExtractedEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({archiveSha256 = false}) {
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
                    if (archiveSha256) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.archiveSha256,
                        referencedTable: $$ExtractedEntriesTableReferences._archiveSha256Table(db),
                        referencedColumn: $$ExtractedEntriesTableReferences._archiveSha256Table(db).sha256,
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

typedef $$ExtractedEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $ExtractedEntriesTable,
      ExtractedEntryRow,
      $$ExtractedEntriesTableFilterComposer,
      $$ExtractedEntriesTableOrderingComposer,
      $$ExtractedEntriesTableAnnotationComposer,
      $$ExtractedEntriesTableCreateCompanionBuilder,
      $$ExtractedEntriesTableUpdateCompanionBuilder,
      (ExtractedEntryRow, $$ExtractedEntriesTableReferences),
      ExtractedEntryRow,
      PrefetchHooks Function({bool archiveSha256})
    >;
typedef $$DecompiledClassesTableCreateCompanionBuilder = DecompiledClassesCompanion Function({
  required String archiveSha256,
  required String entryName,
  required String engine,
  Value<String?> source,
  Value<String?> error,
  required DateTime decompiledAt,
  Value<int> rowid,
});
typedef $$DecompiledClassesTableUpdateCompanionBuilder = DecompiledClassesCompanion Function({
  Value<String> archiveSha256,
  Value<String> entryName,
  Value<String> engine,
  Value<String?> source,
  Value<String?> error,
  Value<DateTime> decompiledAt,
  Value<int> rowid,
});

class $$DecompiledClassesTableFilterComposer extends Composer<_$WorkspaceDatabase, $DecompiledClassesTable> {
  $$DecompiledClassesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get engine =>
      $composableBuilder(column: $table.engine, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => ColumnFilters(column));
}

class $$DecompiledClassesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $DecompiledClassesTable> {
  $$DecompiledClassesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get engine =>
      $composableBuilder(column: $table.engine, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => ColumnOrderings(column));
}

class $$DecompiledClassesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $DecompiledClassesTable> {
  $$DecompiledClassesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => column);

  GeneratedColumn<String> get entryName => $composableBuilder(column: $table.entryName, builder: (column) => column);

  GeneratedColumn<String> get engine => $composableBuilder(column: $table.engine, builder: (column) => column);

  GeneratedColumn<String> get source => $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get error => $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => column);
}

class $$DecompiledClassesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $DecompiledClassesTable,
          DecompiledClassRow,
          $$DecompiledClassesTableFilterComposer,
          $$DecompiledClassesTableOrderingComposer,
          $$DecompiledClassesTableAnnotationComposer,
          $$DecompiledClassesTableCreateCompanionBuilder,
          $$DecompiledClassesTableUpdateCompanionBuilder,
          (DecompiledClassRow, BaseReferences<_$WorkspaceDatabase, $DecompiledClassesTable, DecompiledClassRow>),
          DecompiledClassRow,
          PrefetchHooks Function()
        > {
  $$DecompiledClassesTableTableManager(_$WorkspaceDatabase db, $DecompiledClassesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DecompiledClassesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DecompiledClassesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DecompiledClassesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> archiveSha256 = const Value.absent(),
                Value<String> entryName = const Value.absent(),
                Value<String> engine = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<DateTime> decompiledAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DecompiledClassesCompanion(
                archiveSha256: archiveSha256,
                entryName: entryName,
                engine: engine,
                source: source,
                error: error,
                decompiledAt: decompiledAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String archiveSha256,
                required String entryName,
                required String engine,
                Value<String?> source = const Value.absent(),
                Value<String?> error = const Value.absent(),
                required DateTime decompiledAt,
                Value<int> rowid = const Value.absent(),
              }) => DecompiledClassesCompanion.insert(
                archiveSha256: archiveSha256,
                entryName: entryName,
                engine: engine,
                source: source,
                error: error,
                decompiledAt: decompiledAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecompiledClassesTable, DecompiledClassRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $DecompiledClassesTable, DecompiledClassRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DecompiledClassesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $DecompiledClassesTable,
      DecompiledClassRow,
      $$DecompiledClassesTableFilterComposer,
      $$DecompiledClassesTableOrderingComposer,
      $$DecompiledClassesTableAnnotationComposer,
      $$DecompiledClassesTableCreateCompanionBuilder,
      $$DecompiledClassesTableUpdateCompanionBuilder,
      (DecompiledClassRow, BaseReferences<_$WorkspaceDatabase, $DecompiledClassesTable, DecompiledClassRow>),
      DecompiledClassRow,
      PrefetchHooks Function()
    >;
typedef $$DecompiledArchivesTableCreateCompanionBuilder = DecompiledArchivesCompanion Function({
  required String sha256,
  required int classCount,
  required int failedCount,
  required DateTime decompiledAt,
  Value<int> rowid,
});
typedef $$DecompiledArchivesTableUpdateCompanionBuilder = DecompiledArchivesCompanion Function({
  Value<String> sha256,
  Value<int> classCount,
  Value<int> failedCount,
  Value<DateTime> decompiledAt,
  Value<int> rowid,
});

class $$DecompiledArchivesTableFilterComposer extends Composer<_$WorkspaceDatabase, $DecompiledArchivesTable> {
  $$DecompiledArchivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get failedCount =>
      $composableBuilder(column: $table.failedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => ColumnFilters(column));
}

class $$DecompiledArchivesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $DecompiledArchivesTable> {
  $$DecompiledArchivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get failedCount =>
      $composableBuilder(column: $table.failedCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => ColumnOrderings(column));
}

class $$DecompiledArchivesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $DecompiledArchivesTable> {
  $$DecompiledArchivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sha256 => $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get classCount => $composableBuilder(column: $table.classCount, builder: (column) => column);

  GeneratedColumn<int> get failedCount => $composableBuilder(column: $table.failedCount, builder: (column) => column);

  GeneratedColumn<DateTime> get decompiledAt =>
      $composableBuilder(column: $table.decompiledAt, builder: (column) => column);
}

class $$DecompiledArchivesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $DecompiledArchivesTable,
          DecompiledArchiveRow,
          $$DecompiledArchivesTableFilterComposer,
          $$DecompiledArchivesTableOrderingComposer,
          $$DecompiledArchivesTableAnnotationComposer,
          $$DecompiledArchivesTableCreateCompanionBuilder,
          $$DecompiledArchivesTableUpdateCompanionBuilder,
          (DecompiledArchiveRow, BaseReferences<_$WorkspaceDatabase, $DecompiledArchivesTable, DecompiledArchiveRow>),
          DecompiledArchiveRow,
          PrefetchHooks Function()
        > {
  $$DecompiledArchivesTableTableManager(_$WorkspaceDatabase db, $DecompiledArchivesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DecompiledArchivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DecompiledArchivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DecompiledArchivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sha256 = const Value.absent(),
                Value<int> classCount = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<DateTime> decompiledAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DecompiledArchivesCompanion(
                sha256: sha256,
                classCount: classCount,
                failedCount: failedCount,
                decompiledAt: decompiledAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sha256,
                required int classCount,
                required int failedCount,
                required DateTime decompiledAt,
                Value<int> rowid = const Value.absent(),
              }) => DecompiledArchivesCompanion.insert(
                sha256: sha256,
                classCount: classCount,
                failedCount: failedCount,
                decompiledAt: decompiledAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecompiledArchivesTable, DecompiledArchiveRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $DecompiledArchivesTable, DecompiledArchiveRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DecompiledArchivesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $DecompiledArchivesTable,
      DecompiledArchiveRow,
      $$DecompiledArchivesTableFilterComposer,
      $$DecompiledArchivesTableOrderingComposer,
      $$DecompiledArchivesTableAnnotationComposer,
      $$DecompiledArchivesTableCreateCompanionBuilder,
      $$DecompiledArchivesTableUpdateCompanionBuilder,
      (DecompiledArchiveRow, BaseReferences<_$WorkspaceDatabase, $DecompiledArchivesTable, DecompiledArchiveRow>),
      DecompiledArchiveRow,
      PrefetchHooks Function()
    >;
typedef $$IndexedArchivesTableCreateCompanionBuilder = IndexedArchivesCompanion Function({
  required String sha256,
  required int classCount,
  required int refCount,
  required DateTime indexedAt,
  Value<int> rowid,
});
typedef $$IndexedArchivesTableUpdateCompanionBuilder = IndexedArchivesCompanion Function({
  Value<String> sha256,
  Value<int> classCount,
  Value<int> refCount,
  Value<DateTime> indexedAt,
  Value<int> rowid,
});

final class $$IndexedArchivesTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $IndexedArchivesTable, IndexedArchiveRow> {
  $$IndexedArchivesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$XrefClassesTable, List<XrefClassRow>> _xrefClassesRefsTable(_$WorkspaceDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.xrefClasses,
        aliasName: 'indexed_archives__sha256__xref_classes__archive_sha256',
      );

  $$XrefClassesTableProcessedTableManager get xrefClassesRefs {
    final manager = $$XrefClassesTableTableManager(
      $_db,
      $_db.xrefClasses,
    ).filter((f) => f.archiveSha256.sha256.sqlEquals($_itemColumn<String>('sha256')!));

    final cache = $_typedResult.readTableOrNull(_xrefClassesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$XrefConfigLinksTable, List<XrefConfigLinkRow>> _xrefConfigLinksRefsTable(
    _$WorkspaceDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.xrefConfigLinks,
    aliasName: 'indexed_archives__sha256__xref_config_links__archive_sha256',
  );

  $$XrefConfigLinksTableProcessedTableManager get xrefConfigLinksRefs {
    final manager = $$XrefConfigLinksTableTableManager(
      $_db,
      $_db.xrefConfigLinks,
    ).filter((f) => f.archiveSha256.sha256.sqlEquals($_itemColumn<String>('sha256')!));

    final cache = $_typedResult.readTableOrNull(_xrefConfigLinksRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$IndexedArchivesTableFilterComposer extends Composer<_$WorkspaceDatabase, $IndexedArchivesTable> {
  $$IndexedArchivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> xrefClassesRefs(Expression<bool> Function($$XrefClassesTableFilterComposer f) f) {
    final $$XrefClassesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.xrefClasses,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefClassesTableFilterComposer(
            $db: $db,
            $table: $db.xrefClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> xrefConfigLinksRefs(Expression<bool> Function($$XrefConfigLinksTableFilterComposer f) f) {
    final $$XrefConfigLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.xrefConfigLinks,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefConfigLinksTableFilterComposer(
            $db: $db,
            $table: $db.xrefConfigLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IndexedArchivesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $IndexedArchivesTable> {
  $$IndexedArchivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => ColumnOrderings(column));
}

class $$IndexedArchivesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $IndexedArchivesTable> {
  $$IndexedArchivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sha256 => $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get classCount => $composableBuilder(column: $table.classCount, builder: (column) => column);

  GeneratedColumn<int> get refCount => $composableBuilder(column: $table.refCount, builder: (column) => column);

  GeneratedColumn<DateTime> get indexedAt => $composableBuilder(column: $table.indexedAt, builder: (column) => column);

  Expression<T> xrefClassesRefs<T extends Object>(Expression<T> Function($$XrefClassesTableAnnotationComposer a) f) {
    final $$XrefClassesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.xrefClasses,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefClassesTableAnnotationComposer(
            $db: $db,
            $table: $db.xrefClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> xrefConfigLinksRefs<T extends Object>(
    Expression<T> Function($$XrefConfigLinksTableAnnotationComposer a) f,
  ) {
    final $$XrefConfigLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sha256,
      referencedTable: $db.xrefConfigLinks,
      getReferencedColumn: (t) => t.archiveSha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefConfigLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.xrefConfigLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IndexedArchivesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $IndexedArchivesTable,
          IndexedArchiveRow,
          $$IndexedArchivesTableFilterComposer,
          $$IndexedArchivesTableOrderingComposer,
          $$IndexedArchivesTableAnnotationComposer,
          $$IndexedArchivesTableCreateCompanionBuilder,
          $$IndexedArchivesTableUpdateCompanionBuilder,
          (IndexedArchiveRow, $$IndexedArchivesTableReferences),
          IndexedArchiveRow,
          PrefetchHooks Function({bool xrefClassesRefs, bool xrefConfigLinksRefs})
        > {
  $$IndexedArchivesTableTableManager(_$WorkspaceDatabase db, $IndexedArchivesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$IndexedArchivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$IndexedArchivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$IndexedArchivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sha256 = const Value.absent(),
                Value<int> classCount = const Value.absent(),
                Value<int> refCount = const Value.absent(),
                Value<DateTime> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexedArchivesCompanion(
                sha256: sha256,
                classCount: classCount,
                refCount: refCount,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sha256,
                required int classCount,
                required int refCount,
                required DateTime indexedAt,
                Value<int> rowid = const Value.absent(),
              }) => IndexedArchivesCompanion.insert(
                sha256: sha256,
                classCount: classCount,
                refCount: refCount,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexedArchivesTable, IndexedArchiveRow>(table),
                  $$IndexedArchivesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({xrefClassesRefs = false, xrefConfigLinksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (xrefClassesRefs) db.xrefClasses,
                if (xrefConfigLinksRefs) db.xrefConfigLinks,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (xrefClassesRefs)
                    await $_getPrefetchedDataByColumns<
                      IndexedArchiveRow,
                      $IndexedArchivesTable,
                      XrefClassRow,
                      $XrefClassesTable
                    >(
                      currentTable: table,
                      referencedTable: $$IndexedArchivesTableReferences._xrefClassesRefsTable(db),
                      managerFromTypedResult: (p0) => $$IndexedArchivesTableReferences(db, table, p0).xrefClassesRefs,
                      currentColumn: 'sha256',
                      referencedColumn: 'archive_sha256',
                      typedResults: items,
                    ),
                  if (xrefConfigLinksRefs)
                    await $_getPrefetchedDataByColumns<
                      IndexedArchiveRow,
                      $IndexedArchivesTable,
                      XrefConfigLinkRow,
                      $XrefConfigLinksTable
                    >(
                      currentTable: table,
                      referencedTable: $$IndexedArchivesTableReferences._xrefConfigLinksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$IndexedArchivesTableReferences(db, table, p0).xrefConfigLinksRefs,
                      currentColumn: 'sha256',
                      referencedColumn: 'archive_sha256',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$IndexedArchivesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $IndexedArchivesTable,
      IndexedArchiveRow,
      $$IndexedArchivesTableFilterComposer,
      $$IndexedArchivesTableOrderingComposer,
      $$IndexedArchivesTableAnnotationComposer,
      $$IndexedArchivesTableCreateCompanionBuilder,
      $$IndexedArchivesTableUpdateCompanionBuilder,
      (IndexedArchiveRow, $$IndexedArchivesTableReferences),
      IndexedArchiveRow,
      PrefetchHooks Function({bool xrefClassesRefs, bool xrefConfigLinksRefs})
    >;
typedef $$XrefNamesTableCreateCompanionBuilder = XrefNamesCompanion Function({
  Value<int> id,
  required String name,
  Value<bool> platform,
});
typedef $$XrefNamesTableUpdateCompanionBuilder = XrefNamesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<bool> platform,
});

class $$XrefNamesTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefNamesTable> {
  $$XrefNamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnFilters(column));
}

class $$XrefNamesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefNamesTable> {
  $$XrefNamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => ColumnOrderings(column));
}

class $$XrefNamesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefNamesTable> {
  $$XrefNamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get platform => $composableBuilder(column: $table.platform, builder: (column) => column);
}

class $$XrefNamesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefNamesTable,
          XrefNameRow,
          $$XrefNamesTableFilterComposer,
          $$XrefNamesTableOrderingComposer,
          $$XrefNamesTableAnnotationComposer,
          $$XrefNamesTableCreateCompanionBuilder,
          $$XrefNamesTableUpdateCompanionBuilder,
          (XrefNameRow, BaseReferences<_$WorkspaceDatabase, $XrefNamesTable, XrefNameRow>),
          XrefNameRow,
          PrefetchHooks Function()
        > {
  $$XrefNamesTableTableManager(_$WorkspaceDatabase db, $XrefNamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefNamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefNamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefNamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<bool> platform = const Value.absent(),
          }) => XrefNamesCompanion(id: id, name: name, platform: platform),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<bool> platform = const Value.absent(),
          }) => XrefNamesCompanion.insert(id: id, name: name, platform: platform),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$XrefNamesTable, XrefNameRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $XrefNamesTable, XrefNameRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$XrefNamesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefNamesTable,
      XrefNameRow,
      $$XrefNamesTableFilterComposer,
      $$XrefNamesTableOrderingComposer,
      $$XrefNamesTableAnnotationComposer,
      $$XrefNamesTableCreateCompanionBuilder,
      $$XrefNamesTableUpdateCompanionBuilder,
      (XrefNameRow, BaseReferences<_$WorkspaceDatabase, $XrefNamesTable, XrefNameRow>),
      XrefNameRow,
      PrefetchHooks Function()
    >;
typedef $$XrefClassesTableCreateCompanionBuilder = XrefClassesCompanion Function({
  Value<int> id,
  required String archiveSha256,
  required String entryName,
  required int nameId,
  required int accessFlags,
  required int major,
});
typedef $$XrefClassesTableUpdateCompanionBuilder = XrefClassesCompanion Function({
  Value<int> id,
  Value<String> archiveSha256,
  Value<String> entryName,
  Value<int> nameId,
  Value<int> accessFlags,
  Value<int> major,
});

final class $$XrefClassesTableReferences extends BaseReferences<_$WorkspaceDatabase, $XrefClassesTable, XrefClassRow> {
  $$XrefClassesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $IndexedArchivesTable _archiveSha256Table(_$WorkspaceDatabase db) =>
      db.indexedArchives.createAlias('xref_classes__archive_sha256__indexed_archives__sha256');

  $$IndexedArchivesTableProcessedTableManager get archiveSha256 {
    final $_column = $_itemColumn<String>('archive_sha256')!;

    final manager = $$IndexedArchivesTableTableManager(
      $_db,
      $_db.indexedArchives,
    ).filter((f) => f.sha256.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_archiveSha256Table($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$XrefRefsTable, List<XrefRefRow>> _xrefRefsRefsTable(_$WorkspaceDatabase db) =>
      MultiTypedResultKey.fromTable(db.xrefRefs, aliasName: 'xref_classes__id__xref_refs__class_id');

  $$XrefRefsTableProcessedTableManager get xrefRefsRefs {
    final manager = $$XrefRefsTableTableManager(
      $_db,
      $_db.xrefRefs,
    ).filter((f) => f.classId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_xrefRefsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$XrefClassesTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefClassesTable> {
  $$XrefClassesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get accessFlags =>
      $composableBuilder(column: $table.accessFlags, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get major => $composableBuilder(column: $table.major, builder: (column) => ColumnFilters(column));

  $$IndexedArchivesTableFilterComposer get archiveSha256 {
    final $$IndexedArchivesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableFilterComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> xrefRefsRefs(Expression<bool> Function($$XrefRefsTableFilterComposer f) f) {
    final $$XrefRefsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.xrefRefs,
      getReferencedColumn: (t) => t.classId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefRefsTableFilterComposer(
            $db: $db,
            $table: $db.xrefRefs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$XrefClassesTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefClassesTable> {
  $$XrefClassesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get accessFlags =>
      $composableBuilder(column: $table.accessFlags, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get major =>
      $composableBuilder(column: $table.major, builder: (column) => ColumnOrderings(column));

  $$IndexedArchivesTableOrderingComposer get archiveSha256 {
    final $$IndexedArchivesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableOrderingComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefClassesTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefClassesTable> {
  $$XrefClassesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entryName => $composableBuilder(column: $table.entryName, builder: (column) => column);

  GeneratedColumn<int> get nameId => $composableBuilder(column: $table.nameId, builder: (column) => column);

  GeneratedColumn<int> get accessFlags => $composableBuilder(column: $table.accessFlags, builder: (column) => column);

  GeneratedColumn<int> get major => $composableBuilder(column: $table.major, builder: (column) => column);

  $$IndexedArchivesTableAnnotationComposer get archiveSha256 {
    final $$IndexedArchivesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableAnnotationComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> xrefRefsRefs<T extends Object>(Expression<T> Function($$XrefRefsTableAnnotationComposer a) f) {
    final $$XrefRefsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.xrefRefs,
      getReferencedColumn: (t) => t.classId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefRefsTableAnnotationComposer(
            $db: $db,
            $table: $db.xrefRefs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$XrefClassesTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefClassesTable,
          XrefClassRow,
          $$XrefClassesTableFilterComposer,
          $$XrefClassesTableOrderingComposer,
          $$XrefClassesTableAnnotationComposer,
          $$XrefClassesTableCreateCompanionBuilder,
          $$XrefClassesTableUpdateCompanionBuilder,
          (XrefClassRow, $$XrefClassesTableReferences),
          XrefClassRow,
          PrefetchHooks Function({bool archiveSha256, bool xrefRefsRefs})
        > {
  $$XrefClassesTableTableManager(_$WorkspaceDatabase db, $XrefClassesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefClassesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefClassesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefClassesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> archiveSha256 = const Value.absent(),
                Value<String> entryName = const Value.absent(),
                Value<int> nameId = const Value.absent(),
                Value<int> accessFlags = const Value.absent(),
                Value<int> major = const Value.absent(),
              }) => XrefClassesCompanion(
                id: id,
                archiveSha256: archiveSha256,
                entryName: entryName,
                nameId: nameId,
                accessFlags: accessFlags,
                major: major,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String archiveSha256,
                required String entryName,
                required int nameId,
                required int accessFlags,
                required int major,
              }) => XrefClassesCompanion.insert(
                id: id,
                archiveSha256: archiveSha256,
                entryName: entryName,
                nameId: nameId,
                accessFlags: accessFlags,
                major: major,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable<$XrefClassesTable, XrefClassRow>(table), $$XrefClassesTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({archiveSha256 = false, xrefRefsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (xrefRefsRefs) db.xrefRefs],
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
                    if (archiveSha256) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.archiveSha256,
                        referencedTable: $$XrefClassesTableReferences._archiveSha256Table(db),
                        referencedColumn: $$XrefClassesTableReferences._archiveSha256Table(db).sha256,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (xrefRefsRefs)
                    await $_getPrefetchedDataByColumns<XrefClassRow, $XrefClassesTable, XrefRefRow, $XrefRefsTable>(
                      currentTable: table,
                      referencedTable: $$XrefClassesTableReferences._xrefRefsRefsTable(db),
                      managerFromTypedResult: (p0) => $$XrefClassesTableReferences(db, table, p0).xrefRefsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'class_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$XrefClassesTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefClassesTable,
      XrefClassRow,
      $$XrefClassesTableFilterComposer,
      $$XrefClassesTableOrderingComposer,
      $$XrefClassesTableAnnotationComposer,
      $$XrefClassesTableCreateCompanionBuilder,
      $$XrefClassesTableUpdateCompanionBuilder,
      (XrefClassRow, $$XrefClassesTableReferences),
      XrefClassRow,
      PrefetchHooks Function({bool archiveSha256, bool xrefRefsRefs})
    >;
typedef $$XrefRefsTableCreateCompanionBuilder = XrefRefsCompanion Function({
  required int classId,
  required int kind,
  required int ownerId,
  required int nameId,
  required int descriptorId,
  Value<int> useCount,
  Value<int> flags,
  Value<int> rowid,
});
typedef $$XrefRefsTableUpdateCompanionBuilder = XrefRefsCompanion Function({
  Value<int> classId,
  Value<int> kind,
  Value<int> ownerId,
  Value<int> nameId,
  Value<int> descriptorId,
  Value<int> useCount,
  Value<int> flags,
  Value<int> rowid,
});

final class $$XrefRefsTableReferences extends BaseReferences<_$WorkspaceDatabase, $XrefRefsTable, XrefRefRow> {
  $$XrefRefsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $XrefClassesTable _classIdTable(_$WorkspaceDatabase db) =>
      db.xrefClasses.createAlias('xref_refs__class_id__xref_classes__id');

  $$XrefClassesTableProcessedTableManager get classId {
    final $_column = $_itemColumn<int>('class_id')!;

    final manager = $$XrefClassesTableTableManager($_db, $_db.xrefClasses).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_classIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$XrefRefsTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefRefsTable> {
  $$XrefRefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get descriptorId =>
      $composableBuilder(column: $table.descriptorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get useCount =>
      $composableBuilder(column: $table.useCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get flags => $composableBuilder(column: $table.flags, builder: (column) => ColumnFilters(column));

  $$XrefClassesTableFilterComposer get classId {
    final $$XrefClassesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.xrefClasses,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefClassesTableFilterComposer(
            $db: $db,
            $table: $db.xrefClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefRefsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefRefsTable> {
  $$XrefRefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get descriptorId =>
      $composableBuilder(column: $table.descriptorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get useCount =>
      $composableBuilder(column: $table.useCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get flags =>
      $composableBuilder(column: $table.flags, builder: (column) => ColumnOrderings(column));

  $$XrefClassesTableOrderingComposer get classId {
    final $$XrefClassesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.xrefClasses,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefClassesTableOrderingComposer(
            $db: $db,
            $table: $db.xrefClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefRefsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefRefsTable> {
  $$XrefRefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get ownerId => $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get nameId => $composableBuilder(column: $table.nameId, builder: (column) => column);

  GeneratedColumn<int> get descriptorId => $composableBuilder(column: $table.descriptorId, builder: (column) => column);

  GeneratedColumn<int> get useCount => $composableBuilder(column: $table.useCount, builder: (column) => column);

  GeneratedColumn<int> get flags => $composableBuilder(column: $table.flags, builder: (column) => column);

  $$XrefClassesTableAnnotationComposer get classId {
    final $$XrefClassesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classId,
      referencedTable: $db.xrefClasses,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$XrefClassesTableAnnotationComposer(
            $db: $db,
            $table: $db.xrefClasses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefRefsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefRefsTable,
          XrefRefRow,
          $$XrefRefsTableFilterComposer,
          $$XrefRefsTableOrderingComposer,
          $$XrefRefsTableAnnotationComposer,
          $$XrefRefsTableCreateCompanionBuilder,
          $$XrefRefsTableUpdateCompanionBuilder,
          (XrefRefRow, $$XrefRefsTableReferences),
          XrefRefRow,
          PrefetchHooks Function({bool classId})
        > {
  $$XrefRefsTableTableManager(_$WorkspaceDatabase db, $XrefRefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefRefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefRefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefRefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> classId = const Value.absent(),
                Value<int> kind = const Value.absent(),
                Value<int> ownerId = const Value.absent(),
                Value<int> nameId = const Value.absent(),
                Value<int> descriptorId = const Value.absent(),
                Value<int> useCount = const Value.absent(),
                Value<int> flags = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => XrefRefsCompanion(
                classId: classId,
                kind: kind,
                ownerId: ownerId,
                nameId: nameId,
                descriptorId: descriptorId,
                useCount: useCount,
                flags: flags,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int classId,
                required int kind,
                required int ownerId,
                required int nameId,
                required int descriptorId,
                Value<int> useCount = const Value.absent(),
                Value<int> flags = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => XrefRefsCompanion.insert(
                classId: classId,
                kind: kind,
                ownerId: ownerId,
                nameId: nameId,
                descriptorId: descriptorId,
                useCount: useCount,
                flags: flags,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$XrefRefsTable, XrefRefRow>(table), $$XrefRefsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({classId = false}) {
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
                    if (classId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.classId,
                        referencedTable: $$XrefRefsTableReferences._classIdTable(db),
                        referencedColumn: $$XrefRefsTableReferences._classIdTable(db).id,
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

typedef $$XrefRefsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefRefsTable,
      XrefRefRow,
      $$XrefRefsTableFilterComposer,
      $$XrefRefsTableOrderingComposer,
      $$XrefRefsTableAnnotationComposer,
      $$XrefRefsTableCreateCompanionBuilder,
      $$XrefRefsTableUpdateCompanionBuilder,
      (XrefRefRow, $$XrefRefsTableReferences),
      XrefRefRow,
      PrefetchHooks Function({bool classId})
    >;
typedef $$XrefConfigLinksTableCreateCompanionBuilder = XrefConfigLinksCompanion Function({
  required String archiveSha256,
  required String entryName,
  required int line,
  required int fromNameId,
  required int toNameId,
  Value<int> rowid,
});
typedef $$XrefConfigLinksTableUpdateCompanionBuilder = XrefConfigLinksCompanion Function({
  Value<String> archiveSha256,
  Value<String> entryName,
  Value<int> line,
  Value<int> fromNameId,
  Value<int> toNameId,
  Value<int> rowid,
});

final class $$XrefConfigLinksTableReferences
    extends BaseReferences<_$WorkspaceDatabase, $XrefConfigLinksTable, XrefConfigLinkRow> {
  $$XrefConfigLinksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $IndexedArchivesTable _archiveSha256Table(_$WorkspaceDatabase db) =>
      db.indexedArchives.createAlias('xref_config_links__archive_sha256__indexed_archives__sha256');

  $$IndexedArchivesTableProcessedTableManager get archiveSha256 {
    final $_column = $_itemColumn<String>('archive_sha256')!;

    final manager = $$IndexedArchivesTableTableManager(
      $_db,
      $_db.indexedArchives,
    ).filter((f) => f.sha256.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_archiveSha256Table($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$XrefConfigLinksTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefConfigLinksTable> {
  $$XrefConfigLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get line => $composableBuilder(column: $table.line, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fromNameId =>
      $composableBuilder(column: $table.fromNameId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get toNameId =>
      $composableBuilder(column: $table.toNameId, builder: (column) => ColumnFilters(column));

  $$IndexedArchivesTableFilterComposer get archiveSha256 {
    final $$IndexedArchivesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableFilterComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefConfigLinksTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefConfigLinksTable> {
  $$XrefConfigLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryName =>
      $composableBuilder(column: $table.entryName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get line =>
      $composableBuilder(column: $table.line, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fromNameId =>
      $composableBuilder(column: $table.fromNameId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get toNameId =>
      $composableBuilder(column: $table.toNameId, builder: (column) => ColumnOrderings(column));

  $$IndexedArchivesTableOrderingComposer get archiveSha256 {
    final $$IndexedArchivesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableOrderingComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefConfigLinksTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefConfigLinksTable> {
  $$XrefConfigLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryName => $composableBuilder(column: $table.entryName, builder: (column) => column);

  GeneratedColumn<int> get line => $composableBuilder(column: $table.line, builder: (column) => column);

  GeneratedColumn<int> get fromNameId => $composableBuilder(column: $table.fromNameId, builder: (column) => column);

  GeneratedColumn<int> get toNameId => $composableBuilder(column: $table.toNameId, builder: (column) => column);

  $$IndexedArchivesTableAnnotationComposer get archiveSha256 {
    final $$IndexedArchivesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.archiveSha256,
      referencedTable: $db.indexedArchives,
      getReferencedColumn: (t) => t.sha256,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$IndexedArchivesTableAnnotationComposer(
            $db: $db,
            $table: $db.indexedArchives,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$XrefConfigLinksTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefConfigLinksTable,
          XrefConfigLinkRow,
          $$XrefConfigLinksTableFilterComposer,
          $$XrefConfigLinksTableOrderingComposer,
          $$XrefConfigLinksTableAnnotationComposer,
          $$XrefConfigLinksTableCreateCompanionBuilder,
          $$XrefConfigLinksTableUpdateCompanionBuilder,
          (XrefConfigLinkRow, $$XrefConfigLinksTableReferences),
          XrefConfigLinkRow,
          PrefetchHooks Function({bool archiveSha256})
        > {
  $$XrefConfigLinksTableTableManager(_$WorkspaceDatabase db, $XrefConfigLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefConfigLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefConfigLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefConfigLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> archiveSha256 = const Value.absent(),
                Value<String> entryName = const Value.absent(),
                Value<int> line = const Value.absent(),
                Value<int> fromNameId = const Value.absent(),
                Value<int> toNameId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => XrefConfigLinksCompanion(
                archiveSha256: archiveSha256,
                entryName: entryName,
                line: line,
                fromNameId: fromNameId,
                toNameId: toNameId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String archiveSha256,
                required String entryName,
                required int line,
                required int fromNameId,
                required int toNameId,
                Value<int> rowid = const Value.absent(),
              }) => XrefConfigLinksCompanion.insert(
                archiveSha256: archiveSha256,
                entryName: entryName,
                line: line,
                fromNameId: fromNameId,
                toNameId: toNameId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$XrefConfigLinksTable, XrefConfigLinkRow>(table),
                  $$XrefConfigLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({archiveSha256 = false}) {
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
                    if (archiveSha256) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.archiveSha256,
                        referencedTable: $$XrefConfigLinksTableReferences._archiveSha256Table(db),
                        referencedColumn: $$XrefConfigLinksTableReferences._archiveSha256Table(db).sha256,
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

typedef $$XrefConfigLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefConfigLinksTable,
      XrefConfigLinkRow,
      $$XrefConfigLinksTableFilterComposer,
      $$XrefConfigLinksTableOrderingComposer,
      $$XrefConfigLinksTableAnnotationComposer,
      $$XrefConfigLinksTableCreateCompanionBuilder,
      $$XrefConfigLinksTableUpdateCompanionBuilder,
      (XrefConfigLinkRow, $$XrefConfigLinksTableReferences),
      XrefConfigLinkRow,
      PrefetchHooks Function({bool archiveSha256})
    >;
typedef $$XrefArchiveDepsTableCreateCompanionBuilder = XrefArchiveDepsCompanion Function({
  required String fromSha256,
  required String toSha256,
  required int refCount,
  required int classCount,
  Value<int> rowid,
});
typedef $$XrefArchiveDepsTableUpdateCompanionBuilder = XrefArchiveDepsCompanion Function({
  Value<String> fromSha256,
  Value<String> toSha256,
  Value<int> refCount,
  Value<int> classCount,
  Value<int> rowid,
});

class $$XrefArchiveDepsTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefArchiveDepsTable> {
  $$XrefArchiveDepsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fromSha256 =>
      $composableBuilder(column: $table.fromSha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toSha256 =>
      $composableBuilder(column: $table.toSha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnFilters(column));
}

class $$XrefArchiveDepsTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefArchiveDepsTable> {
  $$XrefArchiveDepsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fromSha256 =>
      $composableBuilder(column: $table.fromSha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toSha256 =>
      $composableBuilder(column: $table.toSha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classCount =>
      $composableBuilder(column: $table.classCount, builder: (column) => ColumnOrderings(column));
}

class $$XrefArchiveDepsTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefArchiveDepsTable> {
  $$XrefArchiveDepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fromSha256 => $composableBuilder(column: $table.fromSha256, builder: (column) => column);

  GeneratedColumn<String> get toSha256 => $composableBuilder(column: $table.toSha256, builder: (column) => column);

  GeneratedColumn<int> get refCount => $composableBuilder(column: $table.refCount, builder: (column) => column);

  GeneratedColumn<int> get classCount => $composableBuilder(column: $table.classCount, builder: (column) => column);
}

class $$XrefArchiveDepsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefArchiveDepsTable,
          XrefArchiveDepRow,
          $$XrefArchiveDepsTableFilterComposer,
          $$XrefArchiveDepsTableOrderingComposer,
          $$XrefArchiveDepsTableAnnotationComposer,
          $$XrefArchiveDepsTableCreateCompanionBuilder,
          $$XrefArchiveDepsTableUpdateCompanionBuilder,
          (XrefArchiveDepRow, BaseReferences<_$WorkspaceDatabase, $XrefArchiveDepsTable, XrefArchiveDepRow>),
          XrefArchiveDepRow,
          PrefetchHooks Function()
        > {
  $$XrefArchiveDepsTableTableManager(_$WorkspaceDatabase db, $XrefArchiveDepsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefArchiveDepsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefArchiveDepsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefArchiveDepsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fromSha256 = const Value.absent(),
                Value<String> toSha256 = const Value.absent(),
                Value<int> refCount = const Value.absent(),
                Value<int> classCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => XrefArchiveDepsCompanion(
                fromSha256: fromSha256,
                toSha256: toSha256,
                refCount: refCount,
                classCount: classCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fromSha256,
                required String toSha256,
                required int refCount,
                required int classCount,
                Value<int> rowid = const Value.absent(),
              }) => XrefArchiveDepsCompanion.insert(
                fromSha256: fromSha256,
                toSha256: toSha256,
                refCount: refCount,
                classCount: classCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$XrefArchiveDepsTable, XrefArchiveDepRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $XrefArchiveDepsTable, XrefArchiveDepRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$XrefArchiveDepsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefArchiveDepsTable,
      XrefArchiveDepRow,
      $$XrefArchiveDepsTableFilterComposer,
      $$XrefArchiveDepsTableOrderingComposer,
      $$XrefArchiveDepsTableAnnotationComposer,
      $$XrefArchiveDepsTableCreateCompanionBuilder,
      $$XrefArchiveDepsTableUpdateCompanionBuilder,
      (XrefArchiveDepRow, BaseReferences<_$WorkspaceDatabase, $XrefArchiveDepsTable, XrefArchiveDepRow>),
      XrefArchiveDepRow,
      PrefetchHooks Function()
    >;
typedef $$XrefUnresolvedTableCreateCompanionBuilder = XrefUnresolvedCompanion Function({
  required String archiveSha256,
  required int nameId,
  required int refCount,
  Value<int> rowid,
});
typedef $$XrefUnresolvedTableUpdateCompanionBuilder = XrefUnresolvedCompanion Function({
  Value<String> archiveSha256,
  Value<int> nameId,
  Value<int> refCount,
  Value<int> rowid,
});

class $$XrefUnresolvedTableFilterComposer extends Composer<_$WorkspaceDatabase, $XrefUnresolvedTable> {
  $$XrefUnresolvedTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnFilters(column));
}

class $$XrefUnresolvedTableOrderingComposer extends Composer<_$WorkspaceDatabase, $XrefUnresolvedTable> {
  $$XrefUnresolvedTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nameId =>
      $composableBuilder(column: $table.nameId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refCount =>
      $composableBuilder(column: $table.refCount, builder: (column) => ColumnOrderings(column));
}

class $$XrefUnresolvedTableAnnotationComposer extends Composer<_$WorkspaceDatabase, $XrefUnresolvedTable> {
  $$XrefUnresolvedTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get archiveSha256 =>
      $composableBuilder(column: $table.archiveSha256, builder: (column) => column);

  GeneratedColumn<int> get nameId => $composableBuilder(column: $table.nameId, builder: (column) => column);

  GeneratedColumn<int> get refCount => $composableBuilder(column: $table.refCount, builder: (column) => column);
}

class $$XrefUnresolvedTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $XrefUnresolvedTable,
          XrefUnresolvedRow,
          $$XrefUnresolvedTableFilterComposer,
          $$XrefUnresolvedTableOrderingComposer,
          $$XrefUnresolvedTableAnnotationComposer,
          $$XrefUnresolvedTableCreateCompanionBuilder,
          $$XrefUnresolvedTableUpdateCompanionBuilder,
          (XrefUnresolvedRow, BaseReferences<_$WorkspaceDatabase, $XrefUnresolvedTable, XrefUnresolvedRow>),
          XrefUnresolvedRow,
          PrefetchHooks Function()
        > {
  $$XrefUnresolvedTableTableManager(_$WorkspaceDatabase db, $XrefUnresolvedTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$XrefUnresolvedTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$XrefUnresolvedTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$XrefUnresolvedTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> archiveSha256 = const Value.absent(),
            Value<int> nameId = const Value.absent(),
            Value<int> refCount = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => XrefUnresolvedCompanion(archiveSha256: archiveSha256, nameId: nameId, refCount: refCount, rowid: rowid),
          createCompanionCallback:
              ({
                required String archiveSha256,
                required int nameId,
                required int refCount,
                Value<int> rowid = const Value.absent(),
              }) => XrefUnresolvedCompanion.insert(
                archiveSha256: archiveSha256,
                nameId: nameId,
                refCount: refCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$XrefUnresolvedTable, XrefUnresolvedRow>(table),
                  BaseReferences<_$WorkspaceDatabase, $XrefUnresolvedTable, XrefUnresolvedRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$XrefUnresolvedTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $XrefUnresolvedTable,
      XrefUnresolvedRow,
      $$XrefUnresolvedTableFilterComposer,
      $$XrefUnresolvedTableOrderingComposer,
      $$XrefUnresolvedTableAnnotationComposer,
      $$XrefUnresolvedTableCreateCompanionBuilder,
      $$XrefUnresolvedTableUpdateCompanionBuilder,
      (XrefUnresolvedRow, BaseReferences<_$WorkspaceDatabase, $XrefUnresolvedTable, XrefUnresolvedRow>),
      XrefUnresolvedRow,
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
  $$ExtractedArchivesTableTableManager get extractedArchives =>
      $$ExtractedArchivesTableTableManager(_db, _db.extractedArchives);
  $$ExtractedEntriesTableTableManager get extractedEntries =>
      $$ExtractedEntriesTableTableManager(_db, _db.extractedEntries);
  $$DecompiledClassesTableTableManager get decompiledClasses =>
      $$DecompiledClassesTableTableManager(_db, _db.decompiledClasses);
  $$DecompiledArchivesTableTableManager get decompiledArchives =>
      $$DecompiledArchivesTableTableManager(_db, _db.decompiledArchives);
  $$IndexedArchivesTableTableManager get indexedArchives =>
      $$IndexedArchivesTableTableManager(_db, _db.indexedArchives);
  $$XrefNamesTableTableManager get xrefNames => $$XrefNamesTableTableManager(_db, _db.xrefNames);
  $$XrefClassesTableTableManager get xrefClasses => $$XrefClassesTableTableManager(_db, _db.xrefClasses);
  $$XrefRefsTableTableManager get xrefRefs => $$XrefRefsTableTableManager(_db, _db.xrefRefs);
  $$XrefConfigLinksTableTableManager get xrefConfigLinks =>
      $$XrefConfigLinksTableTableManager(_db, _db.xrefConfigLinks);
  $$XrefArchiveDepsTableTableManager get xrefArchiveDeps =>
      $$XrefArchiveDepsTableTableManager(_db, _db.xrefArchiveDeps);
  $$XrefUnresolvedTableTableManager get xrefUnresolved => $$XrefUnresolvedTableTableManager(_db, _db.xrefUnresolved);
}
