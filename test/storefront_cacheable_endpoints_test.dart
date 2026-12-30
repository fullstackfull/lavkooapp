import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// J-15 criterion 3: an answer cached for one storefront is never shown for another -- asked of EVERY endpoint the client caches,
/// one at a time, rather than of one of them.
///
/// `dio_cache_storefront_test.dart` proves the rule on `/api/v1/products/latest`, and the rule is endpoint-agnostic by
/// construction: `ApiCacheKey` appends the storefront to the key whatever the path. But the criterion that was left CODED is about
/// the legal documents -- "business pages cached for one storefront are never shown for another" -- and "the mechanism is
/// endpoint-agnostic" is an argument, not a measurement. A terms-of-service page shown to a customer in Kuwait because somebody in
/// Saudi Arabia asked for it first is a legal document in the wrong country, which is not the kind of claim to leave to an
/// argument.
///
/// So this walks the client's own list. The list is read out of the source, not copied into the test: an endpoint added to
/// `_cacheableEndpoints` without being read here would otherwise be cached by the app and asserted by nobody.
const String _cacheWindowPath = '/api/v1/cash';

class _ScriptedAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];

  List<RequestOptions> get catalogueRequests => requests
      .where((RequestOptions options) => options.path != _cacheWindowPath)
      .toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (options.path == _cacheWindowPath) {
      return _json(300000);
    }

    return _json(<String, Object>{
      'storefront': options.headers[AppConstants.storefrontHeader] ?? 'none',
      'path': options.path,
    });
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

/// The endpoints `DioClient` caches, read from `_cacheableEndpoints` in its source.
List<String> _cacheableEndpointsOfTheClient() {
  final String source =
      File('lib/data/datasource/remote/dio/dio_client.dart').readAsStringSync();
  final RegExpMatch? list =
      RegExp(r'_cacheableEndpoints = \[(.*?)\];', dotAll: true)
          .firstMatch(source);

  if (list == null) {
    throw StateError('DioClient no longer declares _cacheableEndpoints');
  }

  return RegExp(r"'([^']+)'")
      .allMatches(list.group(1)!)
      .map((RegExpMatch match) => match.group(1)!)
      .toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late _ScriptedAdapter adapter;

  Future<DioClient> clientWith(Map<String, Object> stored) async {
    DioClient.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.userLoginToken: 'token',
      AppConstants.analyticsClientId: 'test-client-id',
      AppConstants.languageCode: 'en',
      ...stored,
    });
    preferences = await SharedPreferences.getInstance();
    adapter = _ScriptedAdapter();

    return DioClient(
      'https://shop.test',
      Dio()..httpClientAdapter = adapter,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: preferences,
    );
  }

  Future<void> chooseStorefront(DioClient client, String code) async {
    await preferences.setString(AppConstants.storefrontCountry, code);
    client.updateHeader(null, null);
  }

  final List<String> cacheable = _cacheableEndpointsOfTheClient();

  group('the endpoints the app caches', () {
    test('are read from the client itself, and the legal pages are among them',
        () {
      expect(cacheable, contains('/api/v1/business-pages'));
      expect(cacheable, contains('/api/v1/categories'));
      expect(cacheable, isNot(contains('/api/v1/theme/version')),
          reason: 'it is asked to learn whether something changed');
      expect(cacheable.length, greaterThanOrEqualTo(14));
    });

    test('are all cached, which is what makes the rule below matter', () async {
      final DioClient client = await clientWith(<String, Object>{});

      for (final String endpoint in cacheable) {
        await client.get(endpoint);
        await client.get(endpoint);
      }

      expect(
        adapter.catalogueRequests.map((RequestOptions o) => o.path).toList(),
        cacheable,
        reason: 'each endpoint was asked of the server once and answered twice',
      );
    });
  });

  group('while storefronts are on', () {
    for (final String endpoint in cacheable) {
      test('$endpoint cached for one storefront is never shown for another',
          () async {
        final DioClient client = await clientWith(<String, Object>{
          AppConstants.storefrontCountry: 'SA',
        });

        final Response saudi = await client.get(endpoint);
        await chooseStorefront(client, 'KW');
        final Response kuwait = await client.get(endpoint);
        await chooseStorefront(client, 'SA');
        final Response saudiAgain = await client.get(endpoint);

        expect(saudi.data['storefront'], 'SA');
        expect(kuwait.data['storefront'], 'KW',
            reason: "$endpoint answered Kuwait with Saudi Arabia's copy");
        expect(saudiAgain.data['storefront'], 'SA');
        expect(
          adapter.catalogueRequests.length,
          2,
          reason: '$endpoint was fetched once per storefront and no more',
        );

        DioClient.clearMemoryCache();
        final Response saudiFromDisk = await client.get(endpoint);
        await chooseStorefront(client, 'KW');
        final Response kuwaitFromDisk = await client.get(endpoint);

        expect(saudiFromDisk.data['storefront'], 'SA',
            reason: '$endpoint on disk is filed under its own storefront');
        expect(kuwaitFromDisk.data['storefront'], 'KW');
        expect(adapter.catalogueRequests.length, 2,
            reason: '$endpoint came from the disk cache of each storefront');
      });
    }
  }, skip: !StorefrontConfig.enabled);

  group('while storefronts are off', () {
    for (final String endpoint in cacheable) {
      test('$endpoint is cached under the key it always had', () async {
        final DioClient client = await clientWith(<String, Object>{
          AppConstants.storefrontCountry: 'KW',
        });

        final Response first = await client.get(endpoint);
        await client.get(endpoint);

        expect(first.data['storefront'], 'none',
            reason: '$endpoint names no storefront while they are off');
        expect(adapter.catalogueRequests.length, 1);
        expect(
          preferences.getKeys().where((String key) => key.contains('#KW')),
          isEmpty,
          reason: 'no key carries a storefront while storefronts are off',
        );
      });
    }
  }, skip: StorefrontConfig.enabled);
}
