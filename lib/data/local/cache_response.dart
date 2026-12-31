import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:syriapharmacy/data/local/kept_answers.dart';
import 'package:syriapharmacy/features/storefront/storefront_cache_key.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/private_files.dart';
part 'cache_response.g.dart';

class CacheResponse extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get endPoint => text().unique()();
  TextColumn get header => text()();
  TextColumn get response => text()();
  BoolColumn get isSuccess => boolean().withDefault(const Constant(true))(); // Change to BoolColumn
}

/// The answers the client may show again. [key] names the storefront and the language itself.
@DataClassName('KeptRow')
class KeptAnswerRows extends Table {
  TextColumn get key => text()();
  TextColumn get body => text()();
  IntColumn get size => integer()();
  DateTimeColumn get since => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [CacheResponse, KeptAnswerRows])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// The same database over [executor], so a test can run its queries over a database in memory.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) await migrator.createTable(keptAnswerRows);
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(
        name: 'cache_response_new_db',
        native:
            const DriftNativeOptions(databaseDirectory: PrivateFiles.directory));
  }

  /// The key a row is filed under: [endPoint] itself while storefronts are off, and [endPoint] followed by `#<code>` of the storefront the
  /// app's requests are made for while they are on. Every read and write of a row below goes through it, so every cache that keeps rows
  /// here is kept per storefront whatever key its own code builds, and a storefront never reads another's row. It is worked out when a
  /// method is called, before anything is awaited, so an answer is filed for the storefront the caller meant.
  String _rowKey(String endPoint) => StorefrontCacheKey.scoped(
        endPoint,
        storefrontCode: StorefrontScope.current,
      );

  CacheResponseCompanion _filed(CacheResponseCompanion entry) =>
      entry.endPoint.present
          ? entry.copyWith(endPoint: Value(_rowKey(entry.endPoint.value)))
          : entry;

  /// Files [entry]. Its callers look for a row first, and two of them can both find none: the first launch asks for the config twice at
  /// once. The later answer then replaces the earlier, instead of the second write throwing and taking the start of the app with it.
  Future<int> insertCacheResponse(CacheResponseCompanion entry) async {
    final CacheResponseCompanion filed = _filed(entry);
    return await into(cacheResponse).insert(
      filed,
      onConflict:
          DoUpdate((_) => filed, target: <Column>[cacheResponse.endPoint]),
    );
  }


  Future<List<CacheResponseData>> getAllCacheResponses() async {
    return await select(cacheResponse).get();
  }


  Future<CacheResponseData?> getCacheResponseById(String endPoint) async {
    final String rowKey = _rowKey(endPoint);
    return await (select(cacheResponse)..where((tbl) => tbl.endPoint.equals(rowKey)))
        .getSingleOrNull();
  }


  Future<int> updateCacheResponse(String endPoint, CacheResponseCompanion entry) async {
    final String rowKey = _rowKey(endPoint);
    return await (update(cacheResponse)..where((tbl) => tbl.endPoint.equals(rowKey)))
        .write(_filed(entry));
  }


  Future<int> deleteCacheResponse(int id) async {
    return await (delete(cacheResponse)..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<int> deleteCacheResponseByEndpoint(String endPoint) async {
    final String rowKey = _rowKey(endPoint);
    return await (delete(cacheResponse)..where((tbl) => tbl.endPoint.equals(rowKey)))
        .go();
  }

  /// Deletes the rows whose key starts with [prefix]: all of them while storefronts are off, and only the storefront's own while they
  /// are on, so one storefront dropping its rows never drops another's.
  Future<int> deleteCacheResponsesByPrefix(String prefix) async {
    final String? storefrontCode = StorefrontScope.current;
    if (storefrontCode == null) {
      return await (delete(cacheResponse)..where((tbl) => tbl.endPoint.like('$prefix%')))
          .go();
    }

    final List<CacheResponseData> candidates = await (select(cacheResponse)
          ..where((tbl) => tbl.endPoint.like('$prefix%')))
        .get();

    return await _deleteRows(candidates.where((row) =>
        StorefrontCacheKey.isScopedTo(row.endPoint,
            storefrontCode: storefrontCode)));
  }

  /// Deletes every row filed for [storefrontCode], whatever its key. The rows of every other storefront, and the rows filed before
  /// storefronts were on, are left where they are.
  Future<int> deleteCacheResponsesOfStorefront(String storefrontCode) async {
    // The match in the query is a superset (LIKE ignores case); the exact one is made here.
    final List<CacheResponseData> candidates = await (select(cacheResponse)
          ..where((tbl) => tbl.endPoint.like('%#$storefrontCode')))
        .get();

    return await _deleteRows(candidates.where((row) =>
        StorefrontCacheKey.isScopedTo(row.endPoint,
            storefrontCode: storefrontCode)));
  }

  Future<int> _deleteRows(Iterable<CacheResponseData> rows) async {
    final List<int> ids = rows.map((row) => row.id).toList();
    if (ids.isEmpty) return 0;

    return await (delete(cacheResponse)..where((tbl) => tbl.id.isIn(ids))).go();
  }


  Future<int> clearCacheResponses() async {
    return await delete(cacheResponse).go();
  }



}

/// [KeptAnswers] in a table of the app's database: read one at a time, away from the thread that draws, and never more than
/// [KeptAnswersLimit] allows.
class KeptInTheDatabase implements KeptAnswers {
  KeptInTheDatabase(this._database);

  final AppDatabase _database;

  /// How much may come in before the whole is weighed again.
  static const int _betweenWeighings = KeptAnswersLimit.one;
  int _cameIn = 0;

  $KeptAnswerRowsTable get _rows => _database.keptAnswerRows;

  @override
  Future<KeptAnswer?> of(String key) async {
    final KeptRow? row = await (_database.select(_rows)
          ..where((row) => row.key.equals(key)))
        .getSingleOrNull();

    return row == null ? null : (body: row.body, since: row.since);
  }

  @override
  Future<void> keep(String key, String body, {required DateTime since}) async {
    if (body.length > KeptAnswersLimit.one) return _forget([key]);

    await _database.into(_rows).insertOnConflictUpdate(
        KeptRow(key: key, body: body, size: body.length, since: since));
    _cameIn += body.length;
    if (_cameIn >= _betweenWeighings) await tidy(now: since);
  }

  @override
  Future<void> forgetAll() => _database.delete(_rows).go();

  @override
  Future<void> forgetStorefront(String code) async => _forget([
        for (final String key in await _keys())
          if (StorefrontCacheKey.isScopedTo(key, storefrontCode: code)) key
      ]);

  /// What is too old goes, and then the oldest of the rest until it fits.
  Future<void> tidy({required DateTime now}) async {
    _cameIn = 0;
    await (_database.delete(_rows)
          ..where((row) =>
              row.since.isSmallerThanValue(now.subtract(KeptAnswersLimit.age))))
        .go();

    final sizes = _database.selectOnly(_rows)
      ..addColumns([_rows.key, _rows.size])
      ..orderBy([OrderingTerm.desc(_rows.since)]);
    int held = 0;
    final List<String> tooMuch = [
      for (final row in await sizes.get())
        if ((held += row.read(_rows.size)!) > KeptAnswersLimit.all)
          row.read(_rows.key)!
    ];
    await _forget(tooMuch);
  }

  Future<List<String>> _keys() async {
    final keys = _database.selectOnly(_rows)..addColumns([_rows.key]);

    return [for (final row in await keys.get()) row.read(_rows.key)!];
  }

  Future<void> _forget(List<String> keys) async {
    if (keys.isEmpty) return;
    await (_database.delete(_rows)..where((row) => row.key.isIn(keys))).go();
  }
}
