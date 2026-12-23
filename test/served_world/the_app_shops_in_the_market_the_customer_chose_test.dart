import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/reposotories/data_sync_repo.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/domain/repositories/cart_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/repositories/dynamic_theme_repository.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/dynamic_theme_service.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/order/domain/repositories/order_repository.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/shipping/domain/repositories/shipping_repository.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/repositories/storefront_repository.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/main.dart';

import 'served_world.dart';

/// The customer app and the platform, with nothing written by hand between them (f:144, j:393).
///
/// The served world sells in Saudi Arabia and in the Emirates, each with a page of its own whose one section is a gap 41 or 42 high. The
/// customer moves from one to the other, signs in, fills the cart and pays, on delivery and by card, all through the app's own client,
/// controllers and repositories. The card is taken by a provider of the tests beside the server.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const int dubaiProduct = 2;
  const int dubaiDelivery = 71;
  const String dubaiAddress = '1';

  /// What this build and this run lack for the questions below, or null.
  final String? skipped = ServedWorld.skipped ??
      (StorefrontConfig.enabled
          ? null
          : 'This build has no storefronts. Run with --dart-define=GCC_STOREFRONTS_ENABLED=true.');

  test('the address of a test is this machine\'s and no other', () async {
    for (final String other in <String>[
      'https://lavkoo.com',
      'http://lavkoo.com',
      'http://127.0.0.1.example.com',
      'https://127.0.0.1'
    ]) {
      expect(ServedWorld.isOfThisMachine(Uri.parse(other)), isFalse,
          reason: other);
    }
    await HttpOverrides.runWithHttpOverrides(() async {
      await expectLater(http.get(Uri.parse('https://lavkoo.com/')),
          throwsA(isA<StateError>()));
    }, OnlyThisMachine());
  });

  testWidgets(
      'after a switch the app draws the page the server serves for the new storefront',
      (WidgetTester tester) async {
    final _CustomerApp app = await _CustomerApp.opened(tester);

    await tester.runAsync(() => ServedWorld.run((_) => app.theme.sync()));
    await tester.pump();
    expect(app.heightOfThePage(tester), 41);

    await tester.runAsync(() => ServedWorld.run((_) async {
          expect(
              await app.switcher.switchTo(StorefrontCountry.unitedArabEmirates),
              StorefrontSwitch.switched);
          await app.theReloadOfTheSwitch();
        }));
    await tester.pump();
    expect(app.heightOfThePage(tester), 42);
    expect(app.theme.payload.revision, 7);

    await tester.runAsync(() => ServedWorld.run((_) async {
          await app.switcher.switchTo(StorefrontCountry.saudiArabia);
          await app.theReloadOfTheSwitch();
        }));
    await tester.pump();
    expect(app.heightOfThePage(tester), 41);
  }, skip: skipped != null);

  testWidgets('a customer in the Emirates buys on delivery and by card',
      (WidgetTester tester) async {
    final _CustomerApp app = await _CustomerApp.opened(tester);

    await tester.runAsync(() => ServedWorld.run((_) async {
          await app.switcher.switchTo(StorefrontCountry.unitedArabEmirates);
          await app.signIn();

          await app.putInTheCart(
              product: dubaiProduct, delivery: dubaiDelivery);
          _dataOf(await CheckoutRepository(dioClient: app.client)
              .cashOnDeliveryPlaceOrder(
                  addressID: dubaiAddress,
                  billingAddressId: dubaiAddress,
                  couponDiscountAmount: '0',
                  orderNote: '',
                  currentCurrencyCode: 'AED',
                  idempotencyKey: 'the-order-on-delivery'));

          await app.putInTheCart(
              product: dubaiProduct, delivery: dubaiDelivery);
          final Map<String, dynamic> started = _dataOf(
              await CheckoutRepository(dioClient: app.client)
                  .digitalPaymentPlaceOrder('', '1', dubaiAddress, dubaiAddress,
                      '', '0', 'paytabs', false, ''));
          expect(await _payOn(Uri.parse(started['redirect_link'] as String)),
              contains('/payment-success'));

          final List<Map<String, dynamic>> orders = await app.orders();
          expect(<Object?>[
            for (final Map<String, dynamic> order in orders.take(2))
              '${order['payment_method']}, ${order['payment_status']}'
          ], <String>[
            'paytabs, paid',
            'cash_on_delivery, unpaid'
          ]);
        }));
  }, skip: skipped != null);

  if (skipped case final String why) {
    // ignore: avoid_print
    print('Skipped: $why');
  }
}

class _CustomerApp {
  _CustomerApp._(
      this.client, this.theme, this.switcher, this._auth, this._preferences);

  final DioClient client;
  final DynamicThemeController theme;
  final StorefrontSwitcher switcher;
  final AuthRepository _auth;
  final SharedPreferences _preferences;

  /// The app's own classes over a phone that holds nothing yet, with the home page of the server on screen.
  static Future<_CustomerApp> opened(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final AppDatabase database =
        AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    addTearDown(() => StorefrontScope.publish(null));

    final DioClient client = DioClient(ServedWorld.address!, Dio(),
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: preferences);
    final DynamicThemeController theme = DynamicThemeController(
        dynamicThemeServiceInterface: DynamicThemeService(
            dynamicThemeRepositoryInterface: DynamicThemeRepository(
                dioClient: client, localDatabase: database)));
    final StorefrontChangeNotifier change = StorefrontChangeNotifier(
        clearHttpCache: client.clearStorefrontCache,
        clearLocalCache: (_) async {},
        isSignedIn: () => false);
    change.register(theme);
    final StorefrontSwitcher switcher = StorefrontSwitcher(
        storefrontController: StorefrontController(
            storefrontServiceInterface: StorefrontService(
                storefrontRepositoryInterface: StorefrontRepository(
                    dioClient: client, sharedPreferences: preferences)),
            storefrontChoice: StorefrontChoice(preferences)),
        applyHeaders: () => client.updateHeader(null, null),
        changeNotifier: change);
    final AuthRepository auth =
        AuthRepository(dioClient: client, sharedPreferences: preferences);

    await tester.pumpWidget(MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<DynamicThemeController>.value(value: theme),
        ChangeNotifierProvider<AuthController>(
            create: (_) => AuthController(
                authServiceInterface: AuthService(authRepoInterface: auth))),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: Consumer<DynamicThemeController>(
          builder: (BuildContext context, DynamicThemeController theme, _) =>
              Column(children: <Widget>[
            KeyedSubtree(
              key: const Key('page'),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                for (final section in theme.sections)
                  _registry.render(context, section) ?? const SizedBox.shrink(),
              ]),
            ),
          ]),
        ),
      ),
    ));

    return _CustomerApp._(client, theme, switcher, auth, preferences);
  }

  static final _registry = ThemeEngine.buildRegistry();

  double heightOfThePage(WidgetTester tester) =>
      tester.getSize(find.byKey(const Key('page'))).height;

  /// A switch asks for the new page in the background; nothing here asks for it a second time.
  Future<void> theReloadOfTheSwitch() async {
    while (theme.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  Future<void> signIn() async {
    final Map<String, dynamic> answer = _dataOf(await _auth.login(
        'customer-one@example.test', 'password-of-the-test', 'email'));
    await _auth.saveUserToken(answer['token'] as String);
  }

  Future<void> putInTheCart(
      {required int product, required int delivery}) async {
    final Map<String, dynamic> added = _dataOf(await CartRepository(
            dioClient: client,
            dataSyncRepoInterface: DataSyncRepo(
                dioClient: client, sharedPreferences: _preferences))
        .addToCartListData(
            CartModelBody(productId: product, variant: '', quantity: 1),
            <ChoiceOptions>[],
            <int>[],
            0,
            0,
            null));
    expect(added['status'], 1, reason: '$added');

    final ApiResponseModel chosen = await ShippingRepository(dioClient: client)
        .addShippingMethod(delivery, 'all_cart_group');
    expect(chosen.response?.statusCode, 200, reason: '${chosen.error}');
  }

  Future<List<Map<String, dynamic>>> orders() async =>
      (_dataOf(await OrderRepository(dioClient: client).getOrderList(1, 'all'))[
              'orders'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
}

Map<String, dynamic> _dataOf(ApiResponseModel answer) {
  expect(answer.response?.statusCode, 200, reason: '${answer.error}');

  return answer.response!.data as Map<String, dynamic>;
}

/// Pays as the browser inside the app does: it follows the platform to the provider, and the provider's form back. Answers where it landed.
Future<String> _payOn(Uri page) async {
  final HttpClient browser = HttpClient();
  try {
    final String provider =
        await _bodyOf(await (await browser.getUrl(page)).close());
    final Uri back = Uri.parse(_attribute(provider, 'action'));
    final HttpClientRequest form = await browser.postUrl(back)
      ..followRedirects = false
      ..headers.contentType =
          ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8')
      ..write(Uri(queryParameters: <String, String>{
        for (final RegExpMatch field
            in RegExp('name="([^"]+)" value="([^"]*)"').allMatches(provider))
          field[1]!: _plain(field[2]!)
      }).query);
    final HttpClientResponse answer = await form.close();
    await answer.drain<void>();

    return answer.headers.value(HttpHeaders.locationHeader) ?? '';
  } finally {
    browser.close();
  }
}

Future<String> _bodyOf(HttpClientResponse answer) =>
    answer.transform(utf8.decoder).join();

String _attribute(String page, String name) =>
    _plain(RegExp('$name="([^"]+)"').firstMatch(page)![1]!);

String _plain(String written) =>
    written.replaceAll('&amp;', '&').replaceAll('&quot;', '"');
