import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/services/deep_link_resolver.dart';
import 'package:syriapharmacy/features/deep_link/deep_link_storefront_rule.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service.dart';
import 'package:syriapharmacy/features/storefront/stale_storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/push_notification/push_storefront_target.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The app learns its markets from the server, not from a list inside itself: Jordan, which no build of this app was made for, works in it
/// like any other market.
///
/// The answers are the SERVER'S. `ASeventhMarketIsToldToBothAppsTest` in `fullstackfull/lavkoo` configures the market, asks its real routes
/// and records what they say; `tool/sync_customer_v1_shapes.sh` carries the two files here. They go through the real client, over a network
/// that is not there.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the picker offers it, with the money, path and language it was given',
      () async {
    final StorefrontController app = await _started(await _device());

    final StorefrontCountry jordan = _jordanAmong(app.available);

    expect(app.available.map((StorefrontCountry each) => each.code),
        <String>['SA', 'KW', 'JO'],
        reason: 'and of the six of the build, the ones the shop serves');
    expect(<String?>[jordan.currency, jordan.path, jordan.defaultLanguage],
        <String>['JOD', '/jo', 'ar']);
  });

  test('a customer who chose it is in it, and still is after a start offline',
      () async {
    final SharedPreferences device = await _device();
    final StorefrontController app = await _started(device);

    expect(await app.choose(_jordanAmong(app.available)), isTrue);
    expect(app.current.code, 'JO');

    final StorefrontController offline =
        await _started(device, answer: _noNetwork);
    expect(offline.current.code, 'JO');
    expect(offline.current.currency, 'JOD');
    expect(offline.available.map((StorefrontCountry each) => each.code),
        contains('JO'));
  });

  test('a request made in it names it', () async {
    final SharedPreferences device = await _device();
    final StorefrontController app = await _started(device);
    await app.choose(_jordanAmong(app.available));

    final Dio dio = Dio();
    _clientOf(device, dio: dio, answer: _answered);

    expect(dio.options.headers[AppConstants.storefrontHeader], 'JO');
  },
      skip: StorefrontConfig.enabled
          ? false
          : 'a build without storefronts names none');

  test('a link to it opens it, whether the shop reads the link or the app does',
      () async {
    final SharedPreferences device = await _device();
    final StorefrontController app = await _started(device);
    final Uri link = Uri.parse('https://shop.test/jo/products');

    final ResolvedDeepLink answered =
        await DeepLinkResolver(dioClient: _clientOf(device, answer: _answered))
            .resolve(link);
    final ResolvedDeepLink offline = DeepLinkResolver.readLocally(link,
        storefronts: true, markets: app.available);

    for (final ResolvedDeepLink read in <ResolvedDeepLink>[answered, offline]) {
      expect(read.target, 'product_list');
      expect(
          DeepLinkStorefrontTarget.of(
            named: read.storefront,
            current: app.current,
            available: app.available,
            storefronts: true,
          )?.code,
          'JO');
    }
  });

  test('a link the app reads with no network is read by the list it kept',
      () async {
    final SharedPreferences device = await _device();
    await _started(device);

    final ResolvedDeepLink link =
        await DeepLinkResolver(dioClient: _clientOf(device, answer: _noNetwork))
            .resolve(Uri.parse('https://shop.test/jo/products'));

    expect(link.storefront, StorefrontConfig.enabled ? 'JO' : isNull);
    expect(link.target, StorefrontConfig.enabled ? 'product_list' : 'web',
        reason: 'a build without storefronts leaves the link to the browser');
  });

  test('a market the shop does not list is no path of the shop', () async {
    final StorefrontController app = await _started(await _device());

    final ResolvedDeepLink link = DeepLinkResolver.readLocally(
        Uri.parse('https://shop.test/om/products'),
        storefronts: true,
        markets: app.available);

    expect(link.storefront, isNull,
        reason: 'the build knows Oman, and the shop did not name it');
    expect(link.target, 'web');
  });

  test('a notification of it opens it', () async {
    final StorefrontController app = await _started(await _device());

    final StorefrontCountry? target = PushStorefrontTarget.of(
      NotificationBody.fromJson(
          <String, dynamic>{'type': 'order', 'storefront': 'JO'}),
      current: app.current,
      available: app.available,
      enabled: true,
    );

    expect(target?.code, 'JO');
  });

  test('the day the shop closes it, the customer is told that it closed',
      () async {
    final SharedPreferences device = await _device();
    final StorefrontController app = await _started(device);
    await app.choose(_jordanAmong(app.available));

    await device.setString(AppConstants.storefrontList,
        '{"default_country":"KW","storefronts":[{"country":"SA"},{"country":"KW","is_default":true}]}');
    final StaleStorefrontChoice stale =
        StaleStorefrontChoice(device, enabled: true);

    expect((await stale.forgetIfTheServerNoLongerListsIt())?.code, 'JO',
        reason: 'it was Jordan that went away, and not Saudi Arabia');
  });
}

typedef _Answer = Future<ResponseBody> Function(RequestOptions options);

Future<SharedPreferences> _device() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});

  return SharedPreferences.getInstance();
}

/// The app as it starts on [device]: it asks for the markets and offers what it has.
Future<StorefrontController> _started(SharedPreferences device,
    {_Answer answer = _answered}) async {
  final StorefrontController controller = StorefrontController(
    storefrontServiceInterface: StorefrontService(
      storefrontRepositoryInterface: StorefrontRepository(
        dioClient: _clientOf(device, answer: answer),
        sharedPreferences: device,
      ),
      enabled: true,
    ),
    storefrontChoice: StorefrontChoice(device, enabled: true),
  );
  await controller.refresh();

  return controller;
}

DioClient _clientOf(SharedPreferences device,
    {Dio? dio, required _Answer answer}) {
  final Dio client = dio ?? Dio();
  final DioClient made = DioClient(
    'https://shop.test',
    client,
    loggingInterceptor: LoggingInterceptor(),
    sharedPreferences: device,
  );
  client.httpClientAdapter = _Server(answer);

  return made;
}

Future<ResponseBody> _answered(RequestOptions options) async {
  final String recorded = switch (options.uri.path) {
    '/api/v1/storefronts' => 'storefronts',
    AppConstants.deepLinkResolveUri => 'deep-link',
    final String path => throw StateError('nothing was recorded for $path'),
  };

  return ResponseBody.fromString(
    File('test/fixtures/a_seventh_market/$recorded.json').readAsStringSync(),
    200,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Future<ResponseBody> _noNetwork(RequestOptions options) async =>
    throw DioException.connectionError(
        requestOptions: options, reason: 'no network');

StorefrontCountry _jordanAmong(List<StorefrontCountry> markets) =>
    markets.firstWhere((StorefrontCountry each) => each.code == 'JO');

class _Server implements HttpClientAdapter {
  const _Server(this._answer);

  final _Answer _answer;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      _answer(options);

  @override
  void close({bool force = false}) {}
}
