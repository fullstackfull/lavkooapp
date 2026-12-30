import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/screens/checkout_screen.dart';
import 'package:syriapharmacy/features/checkout/screens/digital_payment_order_place_screen.dart';
import 'package:syriapharmacy/features/checkout/widgets/choose_payment_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'a_gateway_page.dart';
import 'app_screen_harness.dart';

const StorefrontCountry _kuwait =
    StorefrontCountry(code: 'KW', path: '/kw', currency: 'KWD', sellable: true);

class _Cart implements CartServiceInterface {
  @override
  Future<dynamic> getCartList({String? couponCode}) async =>
      answered(const <dynamic>[]);

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Shipping implements ShippingServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Checkout implements CheckoutServiceInterface {
  @override
  Future<dynamic> getReferralAmount(String? amount) async =>
      answered(<String, dynamic>{'amount': 0});

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _ACouponOf implements CouponServiceInterface {
  _ACouponOf(this.discount);

  final double discount;

  @override
  Future<dynamic> get(String couponCode) async =>
      answered(<String, dynamic>{'coupon_discount': discount});

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Addresses implements AddressServiceInterface {
  @override
  Future<dynamic> getList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async =>
      <AddressModel>[AddressModel(id: 12, address: 'A street', city: 'Kuwait')];

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Profile implements ProfileServiceInterface {
  @override
  Future<dynamic> getProfileInfo() async =>
      answered(const <String, dynamic>{'id': 1});

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _AGuest implements AuthServiceInterface {
  @override
  String getUserToken() => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _SignedIn implements AuthServiceInterface {
  @override
  bool isLoggedIn() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// The payment page has a connection to the shop at hand, and asks it nothing about a payment that is made later.
class _AskedNothing implements DioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('${invocation.memberName} was asked for');
}

/// One row of `storefront_pay_later_methods`, as the server writes it: `TheAppIsToldTheWaysToPayLaterTest` of the server holds this very shape.
Map<String, dynamic> _row(String keyName,
        {String currency = 'KWD',
        String? minimum = '10.000',
        String? maximum = '500.000'}) =>
    <String, dynamic>{
      'key_name': keyName,
      'additional_datas': <String, dynamic>{
        'gateway_title': '${keyName[0].toUpperCase()}${keyName.substring(1)}',
        'gateway_image': '',
      },
      'currency': currency,
      'minimum': minimum,
      'maximum': maximum,
    };

Map<String, dynamic> _gateway(String keyName) => <String, dynamic>{
      'key_name': keyName,
      'additional_datas': <String, dynamic>{
        'gateway_title': 'By $keyName',
        'gateway_image': '',
      },
    };

List<String?> _keysOf(List<PaymentMethods>? methods) => <String?>[
      for (final PaymentMethods method in methods ?? const <PaymentMethods>[])
        method.keyName
    ];

/// D2-09 in the customer app: an order may be paid later where the server says so, and nothing else may.
///
/// The server names the ways of paying later in a list of their own, each with the orders its provider takes. The checkout offers them after the
/// gateways, to an order whose total is one of those; the server judges the order again when the payment starts. A wallet is never topped up with
/// one, and what is left of an edited order is never paid with one.
///
/// The order of the screens here comes to 21.25: of the storefront's own dinars in a build with storefronts on, and of the platform's dollars in
/// the build that ships, where it is 79.69 riyals.
///
///   flutter test test/an_order_is_paid_later_from_the_app_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/an_order_is_paid_later_from_the_app_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The money the order of the screens is in, and what it comes to.
  final String currency = StorefrontConfig.enabled ? 'KWD' : 'SAR';
  final double total = StorefrontConfig.enabled ? 21.25 : 79.69;
  final double coin = StorefrontConfig.enabled ? 0.001 : 0.01;

  group('what the config answer is read as', () {
    test('a way of paying later carries its currency and its two amounts', () {
      final ConfigModel config = ConfigModel.fromJson(<String, dynamic>{
        'payment_methods': <dynamic>[_gateway('paymob')],
        'storefront_pay_later_methods': <dynamic>[_row('tabby')],
      });
      final PayLaterMethod method = config.storefrontPayLaterMethods!.single;

      expect(<Object?>[
        method.keyName,
        method.additionalDatas?.gatewayTitle,
        method.currency,
        method.minimum,
        method.maximum,
      ], <Object?>[
        'tabby',
        'Tabby',
        'KWD',
        10.0,
        500.0
      ]);
    });

    test('a shop with paying later switched off answers no such key', () {
      final ConfigModel config = ConfigModel.fromJson(<String, dynamic>{
        'payment_methods': <dynamic>[_gateway('paymob')],
      });

      expect(config.storefrontPayLaterMethods, isNull);
      expect(_keysOf(config.checkoutPaymentMethods), <String>['paymob']);
    });

    test('only the checkout is given them, after its gateways', () {
      final ConfigModel config = ConfigModel.fromJson(<String, dynamic>{
        'payment_methods': <dynamic>[_gateway('paymob')],
        'storefront_payment_methods': <dynamic>[_gateway('paymob')],
        'storefront_pay_later_methods': <dynamic>[
          _row('tabby'),
          _row('tamara')
        ],
      });

      expect(_keysOf(config.checkoutPaymentMethods),
          <String>['paymob', 'tabby', 'tamara']);
      expect(_keysOf(config.offeredPaymentMethods), <String>['paymob'],
          reason: 'what tops up a wallet and pays what is left of an order');
    });

    test('a market with no gateway at all may still be paid later', () {
      final ConfigModel config = ConfigModel.fromJson(<String, dynamic>{
        'payment_methods': <dynamic>[],
        'storefront_payment_methods': <dynamic>[],
        'storefront_pay_later_methods': <dynamic>[_row('tabby')],
      });

      expect(_keysOf(config.checkoutPaymentMethods), <String>['tabby']);
    });
  });

  group('the orders it is for', () {
    final PayLaterMethod method = PayLaterMethod.fromJson(
        _row('tabby', minimum: '10.000', maximum: '500.000'));

    test('are the ones from the smallest to the largest, both among them', () {
      expect(<double, bool>{
        for (final double amount in <double>[9.999, 10, 55, 500, 500.001])
          amount: method.takes(amount)
      }, <double, bool>{
        9.999: false,
        10: true,
        55: true,
        500: true,
        500.001: false,
      });
    });

    test('are none when the app cannot say what the order comes to', () {
      expect(method.takes(null), isFalse);
    });

    test('are none when the server named no two amounts', () {
      expect(PayLaterMethod.fromJson(_row('tabby', minimum: null)).takes(55),
          isFalse);
      expect(PayLaterMethod.fromJson(_row('tabby', maximum: null)).takes(55),
          isFalse);
    });
  });

  group('the checkout, built', () {
    late CheckoutController checkout;
    late CouponController coupons;

    Future<void> openTheSheet(
        WidgetTester tester, List<Map<String, dynamic>> payLater,
        {bool takesCash = false}) async {
      final ConfigModel config = shopConfig(systemTaxIncludeStatus: 1)
        ..digitalPayment = true
        ..cashOnDelivery = takesCash
        ..paymentMethodImagePath = 'https://shop.example/gateway'
        ..paymentMethods = <PaymentMethods>[
          PaymentMethods.fromJson(_gateway('paymob'))
        ]
        ..storefrontPayLaterMethods = <PayLaterMethod>[
          for (final Map<String, dynamic> row in payLater)
            PayLaterMethod.fromJson(row)
        ];
      checkout = CheckoutController(checkoutServiceInterface: _Checkout());
      coupons = CouponController(couponRepo: _ACouponOf(2.5));
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();

      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0.75,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 1.25,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'KW',
          listed: const <StorefrontCountry>[_kuwait],
          config: config,
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<CartController>.value(
                value: CartController(cartServiceInterface: _Cart())),
            ChangeNotifierProvider<ShippingController>.value(
                value:
                    ShippingController(shippingServiceInterface: _Shipping())),
            ChangeNotifierProvider<AuthController>.value(
                value: AuthController(authServiceInterface: _SignedIn())),
            ChangeNotifierProvider<LocalizationController>.value(
                value: LocalizationController(
                    sharedPreferences: preferences, dioClient: null)),
            ChangeNotifierProvider<CheckoutController>.value(value: checkout),
            ChangeNotifierProvider<CouponController>.value(value: coupons),
            ChangeNotifierProvider<AddressController>.value(
                value:
                    AddressController(addressServiceInterface: _Addresses())),
            ChangeNotifierProvider<ProfileController>.value(
                value: ProfileController(profileServiceInterface: _Profile())),
          ]);
    }

    Future<void> pressTheWaysToPay(WidgetTester tester) async {
      final Finder door = find
          .descendant(
              of: find.byType(ChoosePaymentWidget),
              matching: find.byType(InkWell))
          .first;
      await tester.ensureVisible(door);
      await tester.tap(door);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PaymentMethodBottomSheetWidget), findsOneWidget);
    }

    Map<String, dynamic> from(double minimum, double maximum,
            {String keyName = 'tabby', String? of}) =>
        _row(keyName,
            currency: of ?? currency,
            minimum: minimum.toStringAsFixed(3),
            maximum: maximum.toStringAsFixed(3));

    testWidgets('offers a way of paying later beside the gateways',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[from(total, total)]);
      await pressTheWaysToPay(tester);

      expect(find.text('By paymob'), findsOneWidget);
      expect(find.text('Tabby'), findsOneWidget,
          reason: 'the order is exactly what its provider takes');
    });

    testWidgets('leaves it out of an order it is not for',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[
        from(total + coin, 500, keyName: 'tabby'),
        from(1, total - coin, keyName: 'tamara'),
        from(1, 500, keyName: 'another', of: 'BHD'),
      ]);
      await pressTheWaysToPay(tester);

      expect(find.text('By paymob'), findsOneWidget);
      for (final String title in <String>['Tabby', 'Tamara', 'Another']) {
        expect(find.text(title), findsNothing, reason: title);
      }
    });

    testWidgets('keeps and shows the very one the customer pressed',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[
        from(total + coin, 500, keyName: 'tabby'),
        from(1, 500, keyName: 'tamara'),
      ]);
      await pressTheWaysToPay(tester);

      await tester.tap(find.text('Tamara'));
      await tester.pump();
      expect(checkout.selectedDigitalPaymentMethodName, 'tamara');

      navigatorOf(tester).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PaymentMethodBottomSheetWidget), findsNothing);
      expect(
          find.descendant(
              of: find.byType(ChoosePaymentWidget),
              matching: find.text('Tamara')),
          findsOneWidget);
    });

    testWidgets(
        'cash stays chosen when it is pressed again, and asks what note is paid with',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[], takesCash: true);
      await pressTheWaysToPay(tester);
      expect(checkout.isCODChecked, isTrue);

      await tester.tap(find.byIcon(Icons.payments_outlined).last);
      await tester.pump();

      expect(checkout.isCODChecked, isTrue);
      expect(find.byType(ChangeAmountField), findsOneWidget);
    });

    testWidgets('a document the shop has not written yet opens nothing',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[]);
      await tester
          .tap(find.text(languageFile('en')['terms_condition'] as String));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(CheckoutScreen), findsOneWidget);
    });

    testWidgets('judges the order as it stands when the sheet is opened',
        (WidgetTester tester) async {
      await openTheSheet(tester, <Map<String, dynamic>>[from(total, 500)]);
      await coupons.applyCoupon(
          tester.element(find.byType(ChoosePaymentWidget)), 'SAVE', 20);
      await tester.pump();
      await pressTheWaysToPay(tester);

      expect(find.text('By paymob'), findsOneWidget);
      expect(find.text('Tabby'), findsNothing,
          reason: 'the coupon took the order under the smallest it takes');
    });
  });

  /// The provider is given one address for whatever was decided, and may add words of its own to it. The app reads the end of a payment out of an
  /// address, so it has to let this one through: the server asks the provider there, and answers with the address that says how it ended.
  testWidgets(
      'a customer who comes back from the provider is told nothing before the server is',
      (WidgetTester tester) async {
    const String shop = '${AppConstants.baseUrl}/payment/bnpl';
    final GatewayPage page = GatewayPage.ofTheApp();
    di.sl.registerSingleton<DioClient>(_AskedNothing());
    addTearDown(di.sl.unregister<DioClient>);
    final CheckoutController checkout =
        CheckoutController(checkoutServiceInterface: _Checkout());
    addTearDown(checkout.dispose);
    await ScreenHarness.open(tester,
        screen: const DigitalPaymentScreen(
            url: '$shop/pay?payment_id=a-payment', orderId: 'null'),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(authServiceInterface: _AGuest())),
          ChangeNotifierProvider<CheckoutController>.value(value: checkout),
        ]);

    for (final String added in <String>[
      '',
      '&status=canceled',
      '&status=failed',
      '&status=success&token=a-token',
    ]) {
      expect(await page.goTo('$shop/return?reference=an-attempt$added'),
          NavigationDecision.navigate,
          reason: added);
    }
    expect(find.byType(DigitalPaymentScreen), findsOneWidget);
  });
}

NavigatorState navigatorOf(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);
