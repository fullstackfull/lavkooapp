// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cache_response.dart';

// ignore_for_file: type=lint
class $CacheResponseTable extends CacheResponse
    with TableInfo<$CacheResponseTable, CacheResponseData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheResponseTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _endPointMeta =
      const VerificationMeta('endPoint');
  @override
  late final GeneratedColumn<String> endPoint = GeneratedColumn<String>(
      'end_point', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _headerMeta = const VerificationMeta('header');
  @override
  late final GeneratedColumn<String> header = GeneratedColumn<String>(
      'header', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _responseMeta =
      const VerificationMeta('response');
  @override
  late final GeneratedColumn<String> response = GeneratedColumn<String>(
      'response', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isSuccessMeta =
      const VerificationMeta('isSuccess');
  @override
  late final GeneratedColumn<bool> isSuccess = GeneratedColumn<bool>(
      'is_success', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_success" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns =>
      [id, endPoint, header, response, isSuccess];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_response';
  @override
  VerificationContext validateIntegrity(Insertable<CacheResponseData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('end_point')) {
      context.handle(_endPointMeta,
          endPoint.isAcceptableOrUnknown(data['end_point']!, _endPointMeta));
    } else if (isInserting) {
      context.missing(_endPointMeta);
    }
    if (data.containsKey('header')) {
      context.handle(_headerMeta,
          header.isAcceptableOrUnknown(data['header']!, _headerMeta));
    } else if (isInserting) {
      context.missing(_headerMeta);
    }
    if (data.containsKey('response')) {
      context.handle(_responseMeta,
          response.isAcceptableOrUnknown(data['response']!, _responseMeta));
    } else if (isInserting) {
      context.missing(_responseMeta);
    }
    if (data.containsKey('is_success')) {
      context.handle(_isSuccessMeta,
          isSuccess.isAcceptableOrUnknown(data['is_success']!, _isSuccessMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CacheResponseData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheResponseData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      endPoint: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_point'])!,
      header: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}header'])!,
      response: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}response'])!,
      isSuccess: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_success'])!,
    );
  }

  @override
  $CacheResponseTable createAlias(String alias) {
    return $CacheResponseTable(attachedDatabase, alias);
  }
}

class CacheResponseData extends DataClass
    implements Insertable<CacheResponseData> {
  final int id;
  final String endPoint;
  final String header;
  final String response;
  final bool isSuccess;
  const CacheResponseData(
      {required this.id,
      required this.endPoint,
      required this.header,
      required this.response,
      required this.isSuccess});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['end_point'] = Variable<String>(endPoint);
    map['header'] = Variable<String>(header);
    map['response'] = Variable<String>(response);
    map['is_success'] = Variable<bool>(isSuccess);
    return map;
  }

  CacheResponseCompanion toCompanion(bool nullToAbsent) {
    return CacheResponseCompanion(
      id: Value(id),
      endPoint: Value(endPoint),
      header: Value(header),
      response: Value(response),
      isSuccess: Value(isSuccess),
    );
  }

  factory CacheResponseData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheResponseData(
      id: serializer.fromJson<int>(json['id']),
      endPoint: serializer.fromJson<String>(json['endPoint']),
      header: serializer.fromJson<String>(json['header']),
      response: serializer.fromJson<String>(json['response']),
      isSuccess: serializer.fromJson<bool>(json['isSuccess']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'endPoint': serializer.toJson<String>(endPoint),
      'header': serializer.toJson<String>(header),
      'response': serializer.toJson<String>(response),
      'isSuccess': serializer.toJson<bool>(isSuccess),
    };
  }

  CacheResponseData copyWith(
          {int? id,
          String? endPoint,
          String? header,
          String? response,
          bool? isSuccess}) =>
      CacheResponseData(
        id: id ?? this.id,
        endPoint: endPoint ?? this.endPoint,
        header: header ?? this.header,
        response: response ?? this.response,
        isSuccess: isSuccess ?? this.isSuccess,
      );
  CacheResponseData copyWithCompanion(CacheResponseCompanion data) {
    return CacheResponseData(
      id: data.id.present ? data.id.value : this.id,
      endPoint: data.endPoint.present ? data.endPoint.value : this.endPoint,
      header: data.header.present ? data.header.value : this.header,
      response: data.response.present ? data.response.value : this.response,
      isSuccess: data.isSuccess.present ? data.isSuccess.value : this.isSuccess,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheResponseData(')
          ..write('id: $id, ')
          ..write('endPoint: $endPoint, ')
          ..write('header: $header, ')
          ..write('response: $response, ')
          ..write('isSuccess: $isSuccess')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, endPoint, header, response, isSuccess);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheResponseData &&
          other.id == this.id &&
          other.endPoint == this.endPoint &&
          other.header == this.header &&
          other.response == this.response &&
          other.isSuccess == this.isSuccess);
}

class CacheResponseCompanion extends UpdateCompanion<CacheResponseData> {
  final Value<int> id;
  final Value<String> endPoint;
  final Value<String> header;
  final Value<String> response;
  final Value<bool> isSuccess;
  const CacheResponseCompanion({
    this.id = const Value.absent(),
    this.endPoint = const Value.absent(),
    this.header = const Value.absent(),
    this.response = const Value.absent(),
    this.isSuccess = const Value.absent(),
  });
  CacheResponseCompanion.insert({
    this.id = const Value.absent(),
    required String endPoint,
    required String header,
    required String response,
    this.isSuccess = const Value.absent(),
  })  : endPoint = Value(endPoint),
        header = Value(header),
        response = Value(response);
  static Insertable<CacheResponseData> custom({
    Expression<int>? id,
    Expression<String>? endPoint,
    Expression<String>? header,
    Expression<String>? response,
    Expression<bool>? isSuccess,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (endPoint != null) 'end_point': endPoint,
      if (header != null) 'header': header,
      if (response != null) 'response': response,
      if (isSuccess != null) 'is_success': isSuccess,
    });
  }

  CacheResponseCompanion copyWith(
      {Value<int>? id,
      Value<String>? endPoint,
      Value<String>? header,
      Value<String>? response,
      Value<bool>? isSuccess}) {
    return CacheResponseCompanion(
      id: id ?? this.id,
      endPoint: endPoint ?? this.endPoint,
      header: header ?? this.header,
      response: response ?? this.response,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (endPoint.present) {
      map['end_point'] = Variable<String>(endPoint.value);
    }
    if (header.present) {
      map['header'] = Variable<String>(header.value);
    }
    if (response.present) {
      map['response'] = Variable<String>(response.value);
    }
    if (isSuccess.present) {
      map['is_success'] = Variable<bool>(isSuccess.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheResponseCompanion(')
          ..write('id: $id, ')
          ..write('endPoint: $endPoint, ')
          ..write('header: $header, ')
          ..write('response: $response, ')
          ..write('isSuccess: $isSuccess')
          ..write(')'))
        .toString();
  }
}

class $KeptAnswerRowsTable extends KeptAnswerRows
    with TableInfo<$KeptAnswerRowsTable, KeptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeptAnswerRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
      'size', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _sinceMeta = const VerificationMeta('since');
  @override
  late final GeneratedColumn<DateTime> since = GeneratedColumn<DateTime>(
      'since', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, body, size, since];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kept_answer_rows';
  @override
  VerificationContext validateIntegrity(Insertable<KeptRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('size')) {
      context.handle(
          _sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('since')) {
      context.handle(
          _sinceMeta, since.isAcceptableOrUnknown(data['since']!, _sinceMeta));
    } else if (isInserting) {
      context.missing(_sinceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  KeptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeptRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      size: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      since: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}since'])!,
    );
  }

  @override
  $KeptAnswerRowsTable createAlias(String alias) {
    return $KeptAnswerRowsTable(attachedDatabase, alias);
  }
}

class KeptRow extends DataClass implements Insertable<KeptRow> {
  final String key;
  final String body;
  final int size;
  final DateTime since;
  const KeptRow(
      {required this.key,
      required this.body,
      required this.size,
      required this.since});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['body'] = Variable<String>(body);
    map['size'] = Variable<int>(size);
    map['since'] = Variable<DateTime>(since);
    return map;
  }

  KeptAnswerRowsCompanion toCompanion(bool nullToAbsent) {
    return KeptAnswerRowsCompanion(
      key: Value(key),
      body: Value(body),
      size: Value(size),
      since: Value(since),
    );
  }

  factory KeptRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeptRow(
      key: serializer.fromJson<String>(json['key']),
      body: serializer.fromJson<String>(json['body']),
      size: serializer.fromJson<int>(json['size']),
      since: serializer.fromJson<DateTime>(json['since']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'body': serializer.toJson<String>(body),
      'size': serializer.toJson<int>(size),
      'since': serializer.toJson<DateTime>(since),
    };
  }

  KeptRow copyWith({String? key, String? body, int? size, DateTime? since}) =>
      KeptRow(
        key: key ?? this.key,
        body: body ?? this.body,
        size: size ?? this.size,
        since: since ?? this.since,
      );
  KeptRow copyWithCompanion(KeptAnswerRowsCompanion data) {
    return KeptRow(
      key: data.key.present ? data.key.value : this.key,
      body: data.body.present ? data.body.value : this.body,
      size: data.size.present ? data.size.value : this.size,
      since: data.since.present ? data.since.value : this.since,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeptRow(')
          ..write('key: $key, ')
          ..write('body: $body, ')
          ..write('size: $size, ')
          ..write('since: $since')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, body, size, since);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeptRow &&
          other.key == this.key &&
          other.body == this.body &&
          other.size == this.size &&
          other.since == this.since);
}

class KeptAnswerRowsCompanion extends UpdateCompanion<KeptRow> {
  final Value<String> key;
  final Value<String> body;
  final Value<int> size;
  final Value<DateTime> since;
  final Value<int> rowid;
  const KeptAnswerRowsCompanion({
    this.key = const Value.absent(),
    this.body = const Value.absent(),
    this.size = const Value.absent(),
    this.since = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeptAnswerRowsCompanion.insert({
    required String key,
    required String body,
    required int size,
    required DateTime since,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        body = Value(body),
        size = Value(size),
        since = Value(since);
  static Insertable<KeptRow> custom({
    Expression<String>? key,
    Expression<String>? body,
    Expression<int>? size,
    Expression<DateTime>? since,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (body != null) 'body': body,
      if (size != null) 'size': size,
      if (since != null) 'since': since,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeptAnswerRowsCompanion copyWith(
      {Value<String>? key,
      Value<String>? body,
      Value<int>? size,
      Value<DateTime>? since,
      Value<int>? rowid}) {
    return KeptAnswerRowsCompanion(
      key: key ?? this.key,
      body: body ?? this.body,
      size: size ?? this.size,
      since: since ?? this.since,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (since.present) {
      map['since'] = Variable<DateTime>(since.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeptAnswerRowsCompanion(')
          ..write('key: $key, ')
          ..write('body: $body, ')
          ..write('size: $size, ')
          ..write('since: $since, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CacheResponseTable cacheResponse = $CacheResponseTable(this);
  late final $KeptAnswerRowsTable keptAnswerRows = $KeptAnswerRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [cacheResponse, keptAnswerRows];
}

typedef $$CacheResponseTableCreateCompanionBuilder = CacheResponseCompanion
    Function({
  Value<int> id,
  required String endPoint,
  required String header,
  required String response,
  Value<bool> isSuccess,
});
typedef $$CacheResponseTableUpdateCompanionBuilder = CacheResponseCompanion
    Function({
  Value<int> id,
  Value<String> endPoint,
  Value<String> header,
  Value<String> response,
  Value<bool> isSuccess,
});

class $$CacheResponseTableFilterComposer
    extends Composer<_$AppDatabase, $CacheResponseTable> {
  $$CacheResponseTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get endPoint => $composableBuilder(
      column: $table.endPoint, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get header => $composableBuilder(
      column: $table.header, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get response => $composableBuilder(
      column: $table.response, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSuccess => $composableBuilder(
      column: $table.isSuccess, builder: (column) => ColumnFilters(column));
}

class $$CacheResponseTableOrderingComposer
    extends Composer<_$AppDatabase, $CacheResponseTable> {
  $$CacheResponseTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endPoint => $composableBuilder(
      column: $table.endPoint, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get header => $composableBuilder(
      column: $table.header, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get response => $composableBuilder(
      column: $table.response, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSuccess => $composableBuilder(
      column: $table.isSuccess, builder: (column) => ColumnOrderings(column));
}

class $$CacheResponseTableAnnotationComposer
    extends Composer<_$AppDatabase, $CacheResponseTable> {
  $$CacheResponseTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get endPoint =>
      $composableBuilder(column: $table.endPoint, builder: (column) => column);

  GeneratedColumn<String> get header =>
      $composableBuilder(column: $table.header, builder: (column) => column);

  GeneratedColumn<String> get response =>
      $composableBuilder(column: $table.response, builder: (column) => column);

  GeneratedColumn<bool> get isSuccess =>
      $composableBuilder(column: $table.isSuccess, builder: (column) => column);
}

class $$CacheResponseTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CacheResponseTable,
    CacheResponseData,
    $$CacheResponseTableFilterComposer,
    $$CacheResponseTableOrderingComposer,
    $$CacheResponseTableAnnotationComposer,
    $$CacheResponseTableCreateCompanionBuilder,
    $$CacheResponseTableUpdateCompanionBuilder,
    (
      CacheResponseData,
      BaseReferences<_$AppDatabase, $CacheResponseTable, CacheResponseData>
    ),
    CacheResponseData,
    PrefetchHooks Function()> {
  $$CacheResponseTableTableManager(_$AppDatabase db, $CacheResponseTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheResponseTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheResponseTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CacheResponseTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> endPoint = const Value.absent(),
            Value<String> header = const Value.absent(),
            Value<String> response = const Value.absent(),
            Value<bool> isSuccess = const Value.absent(),
          }) =>
              CacheResponseCompanion(
            id: id,
            endPoint: endPoint,
            header: header,
            response: response,
            isSuccess: isSuccess,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String endPoint,
            required String header,
            required String response,
            Value<bool> isSuccess = const Value.absent(),
          }) =>
              CacheResponseCompanion.insert(
            id: id,
            endPoint: endPoint,
            header: header,
            response: response,
            isSuccess: isSuccess,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CacheResponseTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CacheResponseTable,
    CacheResponseData,
    $$CacheResponseTableFilterComposer,
    $$CacheResponseTableOrderingComposer,
    $$CacheResponseTableAnnotationComposer,
    $$CacheResponseTableCreateCompanionBuilder,
    $$CacheResponseTableUpdateCompanionBuilder,
    (
      CacheResponseData,
      BaseReferences<_$AppDatabase, $CacheResponseTable, CacheResponseData>
    ),
    CacheResponseData,
    PrefetchHooks Function()>;
typedef $$KeptAnswerRowsTableCreateCompanionBuilder = KeptAnswerRowsCompanion
    Function({
  required String key,
  required String body,
  required int size,
  required DateTime since,
  Value<int> rowid,
});
typedef $$KeptAnswerRowsTableUpdateCompanionBuilder = KeptAnswerRowsCompanion
    Function({
  Value<String> key,
  Value<String> body,
  Value<int> size,
  Value<DateTime> since,
  Value<int> rowid,
});

class $$KeptAnswerRowsTableFilterComposer
    extends Composer<_$AppDatabase, $KeptAnswerRowsTable> {
  $$KeptAnswerRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size => $composableBuilder(
      column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get since => $composableBuilder(
      column: $table.since, builder: (column) => ColumnFilters(column));
}

class $$KeptAnswerRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $KeptAnswerRowsTable> {
  $$KeptAnswerRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size => $composableBuilder(
      column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get since => $composableBuilder(
      column: $table.since, builder: (column) => ColumnOrderings(column));
}

class $$KeptAnswerRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KeptAnswerRowsTable> {
  $$KeptAnswerRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumn<DateTime> get since =>
      $composableBuilder(column: $table.since, builder: (column) => column);
}

class $$KeptAnswerRowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $KeptAnswerRowsTable,
    KeptRow,
    $$KeptAnswerRowsTableFilterComposer,
    $$KeptAnswerRowsTableOrderingComposer,
    $$KeptAnswerRowsTableAnnotationComposer,
    $$KeptAnswerRowsTableCreateCompanionBuilder,
    $$KeptAnswerRowsTableUpdateCompanionBuilder,
    (KeptRow, BaseReferences<_$AppDatabase, $KeptAnswerRowsTable, KeptRow>),
    KeptRow,
    PrefetchHooks Function()> {
  $$KeptAnswerRowsTableTableManager(
      _$AppDatabase db, $KeptAnswerRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KeptAnswerRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KeptAnswerRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KeptAnswerRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<int> size = const Value.absent(),
            Value<DateTime> since = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              KeptAnswerRowsCompanion(
            key: key,
            body: body,
            size: size,
            since: since,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String body,
            required int size,
            required DateTime since,
            Value<int> rowid = const Value.absent(),
          }) =>
              KeptAnswerRowsCompanion.insert(
            key: key,
            body: body,
            size: size,
            since: since,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$KeptAnswerRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $KeptAnswerRowsTable,
    KeptRow,
    $$KeptAnswerRowsTableFilterComposer,
    $$KeptAnswerRowsTableOrderingComposer,
    $$KeptAnswerRowsTableAnnotationComposer,
    $$KeptAnswerRowsTableCreateCompanionBuilder,
    $$KeptAnswerRowsTableUpdateCompanionBuilder,
    (KeptRow, BaseReferences<_$AppDatabase, $KeptAnswerRowsTable, KeptRow>),
    KeptRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CacheResponseTableTableManager get cacheResponse =>
      $$CacheResponseTableTableManager(_db, _db.cacheResponse);
  $$KeptAnswerRowsTableTableManager get keptAnswerRows =>
      $$KeptAnswerRowsTableTableManager(_db, _db.keptAnswerRows);
}
