import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';

/// J-16.5: a language switch with storefronts on clears EVERY cached answer, not only the current storefront's, and refreshes the theme.
///
/// The theme half was already pinned (`storefront_theme_reload_test`). The cache half was a reading of
/// `LocalizationController.setLanguage`, and it is the half with a real failure mode behind it: the app caches an answer under a key
/// that ends in `#<storefront>`, and there is a second method one line away in the same class --
/// `deleteCacheResponsesOfStorefront` -- which deletes one market's rows and leaves the rest. A language switch that called that one
/// would leave a customer who switched to Arabic reading English answers from every market but the one they were standing in, and the
/// rows it left would be served before the network answered, so the wrong language would be what they saw first.
///
/// So the clearing is DRIVEN over a real SQLite database in memory, with rows filed under five markets and under none, and the choice
/// of method is read from the source. Both halves are needed: driving `clearCacheResponses` proves what that method does, and reading
/// the source proves it is the one a language switch calls.
void main() {
  late AppDatabase database;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    database = AppDatabase.forTesting(NativeDatabase.memory());
    StorefrontScope.publish(null);
  });

  tearDown(() async {
    StorefrontScope.publish(null);
    await database.close();
  });

  CacheResponseCompanion row(String endPoint) => CacheResponseCompanion(
        endPoint: Value(endPoint),
        header: const Value('{}'),
        response: const Value('an answer in the language of the moment'),
      );

  /// One answer cached in each market, one cached with no market at all, and two of the same endpoint in different markets.
  Future<void> cacheAnAnswerInEveryMarket() async {
    StorefrontScope.publish(null);
    await database.insertCacheResponse(row('/api/v1/config'));

    for (final String market in <String>['SA', 'AE', 'KW', 'QA', 'BH', 'OM']) {
      StorefrontScope.publish(market);
      await database.insertCacheResponse(row('/api/v1/products/latest'));
      await database.insertCacheResponse(row('/api/v1/business-pages/terms'));
    }
  }

  group('every cached answer goes, whatever market it was filed under', () {
    test('the rows really are filed per market, which is why this matters',
        () async {
      await cacheAnAnswerInEveryMarket();

      final List<String> keys = (await database.getAllCacheResponses())
          .map((CacheResponseData stored) => stored.endPoint)
          .toList();

      expect(keys.length, 13,
          reason: 'one answer with no market and two in each of six markets');
      expect(keys.where((String key) => key.endsWith('#KW')).length, 2,
          reason: 'Kuwait filed its own two');
      expect(keys.where((String key) => key.endsWith('#SA')).length, 2,
          reason: 'and Saudi Arabia its own two');
      expect(keys, contains('/api/v1/config'),
          reason:
              'the answer cached before any market was chosen keeps its bare key');
    });

    test('clearing leaves nothing of any market behind', () async {
      await cacheAnAnswerInEveryMarket();

      final int cleared = await database.clearCacheResponses();

      expect(cleared, 13,
          reason: 'every row was deleted, not the standing market\'s');
      expect(await database.getAllCacheResponses(), isEmpty);
    });

    test('clearing does not depend on which market is standing when it happens',
        () async {
      await cacheAnAnswerInEveryMarket();
      StorefrontScope.publish('OM');

      await database.clearCacheResponses();

      expect(await database.getAllCacheResponses(), isEmpty,
          reason: 'a clear is a clear, whatever market is current');
    });

    /// The method a language switch must NOT use, driven so that the difference between the two is a measured fact and not a worry.
    test(
        'the per-market delete would have left eleven rows, which is the mistake this guards',
        () async {
      await cacheAnAnswerInEveryMarket();

      final int cleared = await database.deleteCacheResponsesOfStorefront('KW');

      expect(cleared, 2, reason: 'the per-market delete takes one market');
      expect((await database.getAllCacheResponses()).length, 11,
          reason: 'and leaves every other market cached in the old language');
    });
  });

  group('what a language switch actually calls', () {
    final String source =
        File('lib/localization/controllers/localization_controller.dart')
            .readAsStringSync();
    final int switchAt = source.indexOf('Future<void> setLanguage(');
    final String body = switchAt < 0 ? '' : source.substring(switchAt);

    test('setLanguage is still there to read', () {
      expect(switchAt, isNonNegative,
          reason:
              'LocalizationController.setLanguage has moved or been renamed');
    });

    test('clears the local answer table, the memory cache and the disk cache',
        () {
      expect(body, contains('clearCacheResponses()'),
          reason: 'the local answer table would keep the old language');
      expect(body, contains('clearMemoryCache()'),
          reason: 'the in-memory cache would keep the old language');
      expect(body, contains('clearDiskCache()'),
          reason: 'the on-disk cache would keep the old language');
    });

    test('clears every market and not one', () {
      expect(body, isNot(contains('deleteCacheResponsesOfStorefront')),
          reason:
              'a language switch that clears one market leaves every other market cached in the old language');
      expect(body, isNot(contains('deleteCacheResponsesByPrefix')),
          reason: 'a prefix is an endpoint family, not a language');
    });

    test(
        'saves the language before it clears, so nothing is refetched in the language just left',
        () {
      final int saved = body.indexOf('_saveLanguage(');
      final int header = body.indexOf('updateHeader(');
      final int cleared = body.indexOf('clearCacheResponses()');

      expect(saved, isNonNegative);
      expect(saved, lessThan(header),
          reason:
              'the client reads the stored language when it builds its headers');
      expect(header, lessThan(cleared),
          reason:
              'clearing before the header is updated refetches in the language just left');
    });

    test(
        'refreshes the composed pages, which are served in the language of the header',
        () {
      expect(body, contains('onLanguageChanged()'),
          reason:
              'a composed page stays on screen in the old language until the theme controller is told');
    });
  });
}
