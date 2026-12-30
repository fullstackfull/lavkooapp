import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service_interface.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';

const StorefrontChange _toTheEmirates = StorefrontChange(
  previous: StorefrontCountry.saudiArabia,
  current: StorefrontCountry.unitedArabEmirates,
  signedIn: false,
);

/// The config of the market the app is standing in, so that what the controller kept names the market it came from.
Map<String, dynamic> _configOf(String market) => <String, dynamic>{
      'system_default_currency': 1,
      'currency_list': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'name': 'Money of $market',
          'symbol': market,
          'code': '$market-CUR',
          'status': true,
          'exchange_rate': 1
        },
      ],
      'payment_methods': <Map<String, dynamic>>[
        <String, dynamic>{'key_name': 'gateway_of_$market'},
      ],
      'storefront_payment_methods': <Map<String, dynamic>>[
        <String, dynamic>{'key_name': 'gateway_of_$market'},
      ],
      'storefront_pay_later_methods': <Map<String, dynamic>>[
        <String, dynamic>{'key_name': 'pay_later_of_$market'},
      ],
    };

/// A shop that answers the config of whichever market is standing when it is asked, and counts the askings.
class _FakeSplashService implements SplashServiceInterface {
  int configAsked = 0;
  final List<String> askedIn = <String>[];

  @override
  Future<dynamic> getConfig() async {
    configAsked++;
    final String market = StorefrontScope.current ?? 'none';
    askedIn.add(market);

    return ApiResponseModel.withSuccess(Response<dynamic>(
      requestOptions: RequestOptions(path: '/config'),
      statusCode: 200,
      data: _configOf(market),
    ));
  }

  @override
  Future<dynamic> getBusinessPages(String type) async =>
      ApiResponseModel.withError('not asked for here');

  @override
  String getCurrency() => '';

  @override
  void setCurrency(String currencyCode) {}

  @override
  void initSharedData() {}

  @override
  void disableIntro() {}

  @override
  bool? showIntro() => false;

  @override
  void hearWhereTheShopSells(
      {required bool inSeveralCountries, required bool nothingIsShownYet}) {}
}

/// J-04.5: the shop's config -- its currencies and its payment methods -- is asked for AGAIN after the customer changes market.
///
/// It had no test, for a stated reason: the reload happens in `SplashController.onStorefrontChanged`, which reaches the screen through
/// `Get.context`, a global navigator key, and `initConfig` then reads the theme controller off that context. So the criterion sat on a
/// reading of two lines. What that reading cannot settle is the thing that breaks: the config is the app's own frame -- the currency a
/// price is printed in and the gateways a checkout offers come out of it -- so a switch that does not re-ask leaves a customer in Dubai
/// paying riyals through a Saudi gateway, and the failure is silent.
///
/// Here the navigator key really is mounted, so `Get.context` answers, and the fake shop answers the config of whichever market is
/// standing when it is asked. Then the question is asked of the controller rather than of the source: how many times was the shop asked,
/// which market was standing each time, and what did the controller keep.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSplashService service;
  late AppDatabase database;
  late SharedPreferences preferences;
  late SplashController controller;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = _FakeSplashService();
    StorefrontScope.publish('SA');
    controller = SplashController(
        splashServiceInterface: service, localDatabase: database);
    await pumpEventQueue();
  });

  tearDown(() async {
    controller.dispose();
    StorefrontScope.publish(null);
    await database.close();
  });

  /// The app as the switch finds it: a mounted navigator, with the theme controller above it so the navigator's own context reaches it.
  Future<void> mountTheApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeController>.value(
        value: ThemeController(sharedPreferences: preferences),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text('a screen of the shop')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the shop is asked for its config again when the market changes',
      (WidgetTester tester) async {
    await mountTheApp(tester);
    expect(service.configAsked, 0, reason: 'nothing has asked yet');

    StorefrontScope.publish('AE');
    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();

    expect(service.configAsked, 1,
        reason: 'the switch did not ask the shop for its config');
    expect(service.askedIn, <String>['AE'],
        reason: 'it must be asked as the new market, not as the one just left');
  });

  testWidgets(
      'what it keeps is the new market\'s currency and the new market\'s gateways',
      (WidgetTester tester) async {
    await mountTheApp(tester);
    StorefrontScope.publish('AE');

    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();

    expect(controller.configModel?.currencyList?.single.code, 'AE-CUR',
        reason:
            'a price would still be printed in the money of the market the customer left');
    expect(controller.configModel?.offeredPaymentMethods?.single.keyName,
        'gateway_of_AE',
        reason:
            'the checkout would still offer the gateways of the market the customer left');
  });

  /// The checkout asks for the ways of paying alone as it opens, so an operator who switched one off since the config was kept is obeyed.
  testWidgets('the checkout re-reads every way of paying as it opens',
      (WidgetTester tester) async {
    await mountTheApp(tester);
    StorefrontScope.publish('AE');
    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();

    StorefrontScope.publish('KW');
    await controller.refreshPaymentMethods();

    expect(
        controller.configModel?.checkoutPaymentMethods
            .map((method) => method.keyName),
        <String>['gateway_of_KW', 'pay_later_of_KW']);
  });

  testWidgets(
      'asking again is not conditional on a screen having read the config before',
      (WidgetTester tester) async {
    await mountTheApp(tester);
    expect(controller.configModel, isNull,
        reason: 'the app has not loaded a config at all yet');

    StorefrontScope.publish('AE');
    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();

    expect(service.configAsked, 1,
        reason:
            'the legal pages are reloaded only if they were loaded; the config is the app\'s frame and is always re-asked');
  });

  testWidgets(
      'a second switch asks again, so the config follows every move and not only the first',
      (WidgetTester tester) async {
    await mountTheApp(tester);

    StorefrontScope.publish('AE');
    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();
    StorefrontScope.publish('KW');
    await controller.onStorefrontChanged(const StorefrontChange(
      previous: StorefrontCountry.unitedArabEmirates,
      current: StorefrontCountry(code: 'KW', path: '/kw', currency: 'KWD'),
      signedIn: false,
    ));
    await tester.pumpAndSettle();

    expect(service.askedIn, <String>['AE', 'KW']);
    expect(controller.configModel?.currencyList?.single.code, 'KW-CUR');
  });

  /// The guard the reload is written behind. A switch that arrives before any screen is up must not throw: the app is still starting,
  /// and the splash screen's own load will ask for the config a moment later.
  testWidgets('a switch with no screen up asks nothing and throws nothing',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    expect(navigatorKey.currentContext, isNull,
        reason: 'the navigator is not mounted, which is the case under test');

    StorefrontScope.publish('AE');
    await controller.onStorefrontChanged(_toTheEmirates);
    await tester.pumpAndSettle();

    expect(service.configAsked, 0);
  });
}
