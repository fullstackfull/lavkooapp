import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// J-12 criterion 2 and J-13 criterion 1: one account for every storefront, and an order history that holds them all.
///
/// Both were CODED on a reading of the source -- "token in prefs, no storefront key in the auth code", "orderUri has no storefront
/// parameter" -- and a reading is not a guard. The day somebody scopes the token by market to "keep the countries apart", a customer who
/// switches market is signed out and their order history empties, and nothing here would have gone red.
///
/// So this is that reading, as a test: the keys a sign-in writes, the files that write them, the addresses the app signs in and reads
/// orders at, and -- on the real client -- the path a request takes with a market stored, which must be the path it always took, because
/// the market travels in the HEADER and never in the account, the token or the route.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> sources = <String, String>{
    for (final FileSystemEntity entity
        in Directory('lib').listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart'))
        entity.path: entity.readAsStringSync(),
  };

  /// The code of a source without its comments, so a sentence about storefronts is not a hit.
  String codeOf(String source) => source
      .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
      .split('\n')
      .map((String line) => line.replaceFirst(RegExp(r'(?<!:)//.*'), ''))
      .join('\n');

  Set<String> filesWithCode(String text) => <String>{
        for (final MapEntry<String, String> source in sources.entries)
          if (codeOf(source.value).contains(text)) source.key,
      };

  final List<String> authCode = <String>[
    for (final String path in sources.keys)
      if (path.startsWith('lib/features/auth/')) path,
  ];

  group('the account', () {
    test(
        'is kept under the keys it always was, and not one of them names a market',
        () {
      const List<String> signInKeys = <String>[
        AppConstants.userLoginToken,
        AppConstants.guestId,
        AppConstants.user,
        AppConstants.userEmail,
        AppConstants.userPassword,
      ];

      expect(signInKeys, <String>[
        'user_login_token',
        'guestId',
        'user',
        'user_email',
        'user_password',
      ]);

      for (final String key in signInKeys) {
        expect(key, isNot(contains('storefront')));
        expect(key, isNot(contains('gcc')));
        expect(key, isNot(matches(RegExp(r'_(sa|ae|kw|qa|bh|om)$'))));
      }
    });

    test('is written by one file, which is not where the market is kept', () {
      // The constant itself is declared in app_constants.dart, which does not name it through `AppConstants`; the files that USE it
      // are the two below, and the one that writes it is the auth repository.
      expect(filesWithCode('userLoginToken = '), <String>{
        'lib/utill/app_constants.dart',
      });
      expect(filesWithCode('AppConstants.userLoginToken'), <String>{
        'lib/data/datasource/remote/dio/dio_client.dart',
        'lib/features/auth/domain/repositories/auth_repository.dart',
      });
      expect(
          filesWithCode('AppConstants.storefrontCountry'),
          isNot(contains(
              'lib/features/auth/domain/repositories/auth_repository.dart')));
    });

    test('is reached by addresses that carry no market, in every build', () {
      const List<String> authAddresses = <String>[
        AppConstants.loginUri,
        AppConstants.registrationUri,
        AppConstants.registerWithOtp,
        AppConstants.registerWithSocialMedia,
        AppConstants.tokenUri,
      ];

      for (final String address in authAddresses) {
        expect(address, startsWith('/api/v1/'));
        expect(address, isNot(contains('storefront')));
        expect(address, isNot(contains('country')));
        expect(address, isNot(matches(RegExp(r'/(sa|ae|kw|qa|bh|om)/'))));
      }
    });

    test(
        'is the only thing the sign-in files know about a market, and that is the marketing topics of a sign-out',
        () {
      final Map<String, String> mentions = <String, String>{};
      for (final String path in authCode) {
        final RegExpMatch? match =
            RegExp(r'[Ss]torefront\w*').firstMatch(codeOf(sources[path]!));
        if (match != null) {
          mentions[path] = match.group(0)!;
        }
      }

      expect(mentions, <String, String>{
        'lib/features/auth/domain/repositories/auth_repository.dart':
            'storefront_topic_subscriber',
      });
    });
  });

  group('the order history', () {
    test('is asked for at an address that carries no market', () {
      const List<String> orderAddresses = <String>[
        AppConstants.orderUri,
        AppConstants.orderDetailsUri,
        AppConstants.orderDetailsTrack,
      ];

      for (final String address in orderAddresses) {
        expect(address, startsWith('/api/v1/'));
        expect(address, isNot(contains('storefront')));
        expect(address, isNot(contains('country')));
        expect(address, isNot(matches(RegExp(r'/(sa|ae|kw|qa|bh|om)/'))));
      }

      expect(AppConstants.orderUri, contains('/customer/order/list'));
    });
  });

  group('on the real client, with a market stored', () {
    late _PathRecordingAdapter adapter;

    Future<DioClient> clientWith(Map<String, Object> stored) async {
      DioClient.clearMemoryCache();
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.userLoginToken: 'token',
        AppConstants.analyticsClientId: 'test-client-id',
        AppConstants.languageCode: 'en',
        ...stored,
      });
      adapter = _PathRecordingAdapter();

      return DioClient(
        'https://shop.test',
        Dio()..httpClientAdapter = adapter,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance(),
      );
    }

    test(
        'signing in and reading the orders go to the addresses they always did',
        () async {
      final DioClient client = await clientWith(
          <String, Object>{AppConstants.storefrontCountry: 'KW'});

      await client.post(AppConstants.loginUri,
          data: <String, String>{'email': 'a@b.test'});
      await client.get('${AppConstants.orderUri}0');

      expect(
        adapter.paths,
        <String>[AppConstants.loginUri, '/api/v1/customer/order/list'],
        reason: 'the market travels in the header, never in the path',
      );
    });

    test(
        'the token the client signs a request with is the one account token, whatever is stored',
        () async {
      final DioClient client = await clientWith(
          <String, Object>{AppConstants.storefrontCountry: 'AE'});

      await client.get('${AppConstants.orderUri}0');

      expect(adapter.authorizations, <String>['Bearer token']);
    });
  });
}

/// Records the path and the credential of every request, and answers each with an empty object.
class _PathRecordingAdapter implements HttpClientAdapter {
  final List<String> paths = <String>[];
  final List<String> authorizations = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    final Object? authorization = options.headers['Authorization'];
    if (authorization != null) {
      authorizations.add(authorization.toString());
    }

    return ResponseBody.fromString(
      jsonEncode(<String, Object>{}),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
