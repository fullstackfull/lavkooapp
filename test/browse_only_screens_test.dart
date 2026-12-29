import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/screens/checkout_screen.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_refusal.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_browse_only_notice.dart';

import 'app_screen_harness.dart';

/// The two storefronts these tests put a customer on: the Emirates, which the server lists but has not approved for sales, and the
/// Emirates once it has.
const StorefrontCountry _browseOnlyEmirates = StorefrontCountry(
    code: 'AE', path: '/ae', currency: 'AED', sellable: false);
const StorefrontCountry _sellingEmirates =
    StorefrontCountry(code: 'AE', path: '/ae', currency: 'AED', sellable: true);

/// Saudi Arabia as the server would mark it if it stopped selling. The flag-off group lists it so that the dormancy it proves does not
/// rest on the default storefront's own `sellable` default: with storefronts off the customer is Saudi whatever they chose, and the
/// stored answer about Saudi Arabia must not be read either. Without it, taking the dormancy guard out of `StorefrontChoice.canSell`
/// changed nothing in that group (mutation M7, which survived until this was added).
const StorefrontCountry _stoppedSaudiArabia = StorefrontCountry(
    code: 'SA', path: '/sa', currency: 'SAR', sellable: false);

class _Cart implements CartServiceInterface {
  _Cart(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  Future<dynamic> getCartList({String? couponCode}) async => answered(rows);

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Shipping implements ShippingServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Checkout implements CheckoutServiceInterface {
  final List<Symbol> requests = <Symbol>[];

  @override
  Future<dynamic> getReferralAmount(String? amount) async =>
      answered(<String, dynamic>{'amount': 0});

  @override
  dynamic noSuchMethod(Invocation invocation) {
    requests.add(invocation.memberName);

    return answeredWithNothing();
  }
}

class _Coupons implements CouponServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// One saved address, as the controller hands the screen its list.
class _Addresses implements AddressServiceInterface {
  @override
  Future<dynamic> getList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async =>
      <AddressModel>[
        AddressModel(
            id: 12,
            contactPersonName: 'A customer',
            addressType: 'home',
            address: 'A street',
            city: 'Dubai',
            country: 'AE',
            phone: '0500000000'),
      ];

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

class _SignedIn implements AuthServiceInterface {
  @override
  bool isLoggedIn() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A server that refuses every order: a placement is answered as the storefront gate answers one, with 422 and its own sentence.
class _RefusingServer implements HttpClientAdapter {
  _RefusingServer(this.message);

  final String message;
  final List<String> placements = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final String path = options.uri.path;
    final bool isPlacement =
        path.contains('order/') || path.contains('digital-payment');
    if (isPlacement) {
      placements.add(path);
    }

    return ResponseBody.fromString(
      isPlacement
          ? jsonEncode(<String, String>{
              'code': StorefrontRefusal.code,
              'message': message,
            })
          : path.contains('referral')
              ? jsonEncode(<String, Object>{'amount': 0})
              : '[]',
      isPlacement ? 422 : 200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// One row of the cart, as the server answers it: two of a ten-riyal product, nothing discounted.
Map<String, dynamic> _cartRow() => <String, dynamic>{
      'id': 1,
      'product_id': 31,
      'name': 'Vitamin C',
      'seller': 'admin',
      'thumbnail': 'p.png',
      'seller_id': 1,
      'seller_is': 'admin',
      'image': 'p.png',
      'price': 10.0,
      'discounted_price': null,
      'quantity': 2,
      'max_quantity': 10,
      'variant': '',
      'discount': 0.0,
      'discount_type': 'amount',
      'tax': 0.0,
      'tax_model': 'exclude',
      'tax_type': 'percent',
      'cart_group_id': 'admin-1',
      'shop_info': 'Shop',
      'shipping_cost': 0,
      'product_type': 'physical',
      'slug': 'vitamin-c',
      'minimum_order_amount_info': 0,
      'is_product_available': 1,
      'is_checked': 1,
      'applied_tax': 0.0,
      'applied_tax_type': 'percent',
      'shipping_cost_tax': 0.0,
      'product': <String, dynamic>{
        'id': 31,
        'name': 'Vitamin C',
        'slug': 'vitamin-c',
        'minimum_order_qty': 1,
        'total_current_stock': 10,
      },
    };

CartController _cartWithOneRow() => CartController(
    cartServiceInterface: _Cart(<Map<String, dynamic>>[_cartRow()]));

List<SingleChildWidget> _cartProviders(CartController cart) =>
    <SingleChildWidget>[
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<ShippingController>.value(
          value: ShippingController(shippingServiceInterface: _Shipping())),
      ChangeNotifierProvider<AuthController>.value(
          value: AuthController(authServiceInterface: _SignedIn())),
      ChangeNotifierProvider<CouponController>.value(
          value: CouponController(couponRepo: _Coupons())),
    ];

List<SingleChildWidget> _checkoutProviders(CheckoutController checkout,
        {CartController? cart}) =>
    <SingleChildWidget>[
      ..._cartProviders(cart ?? _cartWithOneRow()),
      ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ChangeNotifierProvider<AddressController>.value(
          value: AddressController(addressServiceInterface: _Addresses())),
      ChangeNotifierProvider<ProfileController>.value(
          value: ProfileController(profileServiceInterface: _Profile())),
    ];

/// The shop's config with a gateway to pay by card through, which the checkout names once the customer has chosen it.
ConfigModel _configWithOneGateway() {
  final List<PaymentMethods> gateways = <PaymentMethods>[
    PaymentMethods(
        keyName: 'gateway',
        additionalDatas: AdditionalDatas(gatewayTitle: 'Gateway')),
  ];

  return shopConfig()
    ..paymentMethods = gateways
    ..storefrontPaymentMethods = gateways;
}

const CheckoutScreen _checkoutOfOneRow = CheckoutScreen(
    cartList: <CartModel>[],
    discount: 0,
    tax: 0,
    totalOrderAmount: 20,
    shippingFee: 0,
    quantity: 2,
    hasPhysical: true);

/// The colour the cart paints its Checkout button in: the shop's own colour while a sale may start, the disabled colour while it
/// may not. It is read off the box the real screen built, not off the source.
Color _cartCheckoutButtonColour(WidgetTester tester) {
  final Finder label = find.text(words('en', 'checkout'));
  final Finder box =
      find.ancestor(of: label.last, matching: find.byType(Container)).first;

  return ((tester.widget<Container>(box).decoration) as BoxDecoration).color!;
}

/// The customer has chosen their saved address and ticked the terms, which is everything the checkout asks of them before its Proceed
/// button is its own to offer. It is done after the screen is built, because the screen's own `initState` resets the tick.
Future<void> _customerIsReadyToOrder(
    WidgetTester tester, CheckoutController checkout) async {
  checkout.setAddressIndex(0);
  checkout.toggleTermsCheck();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// I2-10 criterion 5 and I2-13 criterion 1, the screens: the cart and the checkout a customer actually sees on a storefront the server
/// has not approved for sales. Both screens are built here — the app's own `CartScreen` and `CheckoutScreen`, through the app's provider
/// tree and its global navigator key — and what they draw is read out of the tree: the words of the notice, the colour the cart paints
/// its Checkout button, whether the checkout's Proceed button can be pressed at all, and what happens when a customer presses them.
///
/// The gate the screens read is `StorefrontController.saleGate`, which asks `StorefrontChoice`; the choice takes whether storefronts
/// are on as a parameter, so the screens can be read in both builds. The group that leaves that parameter out is the dormancy proof:
/// in a build with storefronts off, a customer stored on a storefront the server lists as not sellable sees the cart and the checkout
/// exactly as a Saudi customer sees them today.
///
///   flutter test test/browse_only_screens_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/browse_only_screens_test.dart
///
/// What this does not cover: the screens were not run on a device, and only one width and one text size are looked at (the notice's own
/// widget is looked at narrow and large by storefront_browse_only_notice_test.dart). The refusing server of the last group answers as the
/// backend's gate does; that the backend does answer so is its own suite's to prove.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final String notice = words('en', 'storefront_browse_only_notice');
  final String noticeInArabic = words('ar', 'storefront_browse_only_notice');

  group('the cart screen, built, on a storefront that may not sell', () {
    testWidgets('shows the notice in the words of the language file',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          providers: _cartProviders(_cartWithOneRow()));

      expect(find.byType(StorefrontBrowseOnlyNotice), findsOneWidget);
      expect(find.text(notice), findsOneWidget);
    });

    testWidgets('shows the notice in Arabic when the app is in Arabic',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          locale: const Locale('ar'),
          providers: _cartProviders(_cartWithOneRow()));

      expect(find.text(noticeInArabic), findsOneWidget);
      expect(noticeInArabic, isNot(notice));
    });

    testWidgets('paints its Checkout button in the disabled colour',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          providers: _cartProviders(_cartWithOneRow()));

      final ThemeData theme = Theme.of(tester.element(find.byType(CartScreen)));

      expect(_cartCheckoutButtonColour(tester), theme.disabledColor);
      expect(_cartCheckoutButtonColour(tester), isNot(theme.primaryColor));
    });

    testWidgets(
        'answers a press of Checkout with the notice and goes no further',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          providers: _cartProviders(_cartWithOneRow()));

      // Every message the framework reports from the press is collected, so the press is shown to have done one thing and nothing
      // else: the checkout screen is reached through the router, which this app is built without here, so an attempt to open it
      // would be reported as well.
      final List<String> reported = <String>[];
      final void Function(FlutterErrorDetails)? previously =
          FlutterError.onError;
      FlutterError.onError =
          (FlutterErrorDetails details) => reported.add(details.toString());
      addTearDown(() => FlutterError.onError = previously);

      await tester.tap(find.text(words('en', 'checkout')).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The notice twice: the card at the top of the cart, and the message the press put up.
      expect(find.text(notice), findsNWidgets(2));
      expect(find.byType(CheckoutScreen), findsNothing);

      // Every message the press reports is the cart's own bottom bar being 0.2 of a pixel short of its contents while a message is up,
      // which it is for every warning the cart shows and which this branch did not introduce (see the lane's report). Anything else the
      // press reported — an attempt to route to the checkout above all — lands here and fails.
      for (final String message in reported) {
        expect(message, contains('overflowed'), reason: message);
        expect(message, contains('cart_screen.dart'), reason: message);
      }
    });
  });

  group('the cart screen, built, on a storefront that may sell', () {
    testWidgets('shows no notice and paints Checkout in the shop\'s colour',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_sellingEmirates],
          storefrontsEnabled: true,
          providers: _cartProviders(_cartWithOneRow()));

      final ThemeData theme = Theme.of(tester.element(find.byType(CartScreen)));

      expect(find.byType(StorefrontBrowseOnlyNotice), findsNothing);
      expect(find.text(notice), findsNothing);
      expect(_cartCheckoutButtonColour(tester), theme.primaryColor);
    });
  });

  group('the checkout screen, built, on a storefront that may not sell', () {
    testWidgets('shows the notice and its Proceed button cannot be pressed',
        (WidgetTester tester) async {
      final CheckoutController checkout =
          CheckoutController(checkoutServiceInterface: _Checkout());

      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          providers: _checkoutProviders(checkout));
      await _customerIsReadyToOrder(tester, checkout);

      expect(find.byType(StorefrontBrowseOnlyNotice), findsOneWidget);
      expect(find.text(notice), findsOneWidget);
      expect(checkout.isAcceptTerms, isTrue);
      expect(checkout.addressIndex, 0);
      expect(
          tester
              .widget<CustomButton>(
                  find.widgetWithText(CustomButton, words('en', 'proceed')))
              .onTap,
          isNull);
    });

    testWidgets('shows the notice in Arabic when the app is in Arabic',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_browseOnlyEmirates],
          storefrontsEnabled: true,
          locale: const Locale('ar'),
          providers: _checkoutProviders(
              CheckoutController(checkoutServiceInterface: _Checkout())));

      expect(find.text(noticeInArabic), findsOneWidget);
    });
  });

  testWidgets(
      'the checkout of a basket that was changed meanwhile leads back to the basket',
      (WidgetTester tester) async {
    final List<Map<String, dynamic>> rows = [_cartRow()];
    final CartController cart =
        CartController(cartServiceInterface: _Cart(rows));
    await ScreenHarness.open(tester,
        screen: CheckoutScreen(
            cartList: [CartModel.fromJson(_cartRow())],
            discount: 0,
            tax: 0,
            totalOrderAmount: 20,
            shippingFee: 0,
            quantity: 2,
            hasPhysical: true),
        customerOn: 'AE',
        listed: const <StorefrontCountry>[_sellingEmirates],
        storefrontsEnabled: true,
        providers: _checkoutProviders(
            CheckoutController(checkoutServiceInterface: _Checkout()),
            cart: cart));
    expect(find.text(words('en', 'proceed')), findsOneWidget);

    rows.single['quantity'] = 3;
    await cart.getCartData(tester.element(find.byType(CheckoutScreen)));
    await tester.pumpAndSettle();
    expect(find.text(words('en', 'proceed')), findsNothing);
    expect(find.text(words('en', 'basket_has_changed')), findsOneWidget);
    expect(find.text(words('en', 'look_at_the_basket')), findsOneWidget);
  });

  for (final changed
      in <String, Object>{'quantity': 3, 'price': 12.5}.entries) {
    testWidgets(
        'a basket whose ${changed.key} was changed on another device is read again before it is ordered, and is not ordered',
        (WidgetTester tester) async {
      final List<Map<String, dynamic>> rows = [_cartRow()];
      final _Checkout service = _Checkout();
      final CheckoutController checkout =
          CheckoutController(checkoutServiceInterface: service);
      await ScreenHarness.open(tester,
          screen: CheckoutScreen(
              cartList: [CartModel.fromJson(_cartRow())],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_sellingEmirates],
          storefrontsEnabled: true,
          providers: _checkoutProviders(checkout,
              cart: CartController(cartServiceInterface: _Cart(rows))));
      await _customerIsReadyToOrder(tester, checkout);
      checkout.setOfflineChecked('cod');
      await tester.pumpAndSettle();

      rows.single[changed.key] = changed.value;
      await tester
          .tap(find.widgetWithText(CustomButton, words('en', 'proceed')));
      await tester.pumpAndSettle();

      expect(service.requests, isNot(contains(#cashOnDeliveryPlaceOrder)));
      expect(find.text(words('en', 'basket_has_changed')), findsOneWidget);
    });
  }

  group('the checkout screen, built, on a storefront that may sell', () {
    testWidgets(
        'shows no notice and its Proceed button can be pressed once the terms are accepted',
        (WidgetTester tester) async {
      final CheckoutController checkout =
          CheckoutController(checkoutServiceInterface: _Checkout());

      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[_sellingEmirates],
          storefrontsEnabled: true,
          providers: _checkoutProviders(checkout));
      await _customerIsReadyToOrder(tester, checkout);

      expect(find.byType(StorefrontBrowseOnlyNotice), findsNothing);
      expect(find.text(notice), findsNothing);
      expect(
          tester
              .widget<CustomButton>(
                  find.widgetWithText(CustomButton, words('en', 'proceed')))
              .onTap,
          isNotNull);
    });
  });

  group('the checkout screen a customer presses Proceed on', () {
    for (final String language in <String>['en', 'ar']) {
      testWidgets(
          'shows in $language the refusal the controller handed its callback, and sends no order',
          (WidgetTester tester) async {
        final _Checkout service = _Checkout();
        final CheckoutController checkout =
            CheckoutController(checkoutServiceInterface: service);

        final ScreenHarness harness = await ScreenHarness.open(tester,
            screen: const CheckoutScreen(
                cartList: <CartModel>[],
                discount: 0,
                tax: 0,
                totalOrderAmount: 20,
                shippingFee: 0,
                quantity: 2,
                hasPhysical: true),
            customerOn: 'AE',
            listed: const <StorefrontCountry>[_sellingEmirates],
            storefrontsEnabled: true,
            locale: Locale(language),
            providers: _checkoutProviders(checkout));
        await _customerIsReadyToOrder(tester, checkout);
        checkout.setOfflineChecked('cod');
        await tester.pump();

        // The screen was built while the Emirates could sell, so its button is live. The server's newer answer arrives before the
        // customer presses it: the controller reads that answer, not the one the button was drawn from.
        await StoredStorefronts(harness.preferences)
            .save(const <StorefrontCountry>[_browseOnlyEmirates]);
        final Finder button =
            find.widgetWithText(CustomButton, words(language, 'proceed'));

        expect(tester.widget<CustomButton>(button).onTap, isNotNull);

        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // The notice is the one the controller read out of the language files for the language the app is in, and the screen put it up.
        // The page is drawn again when the basket was read, so from then on it says the same itself.
        final Finder said =
            find.text(words(language, 'storefront_browse_only_notice'));
        expect(find.descendant(of: find.byType(SnackBar), matching: said),
            findsOneWidget);
        expect(
            find.descendant(
                of: find.byType(StorefrontBrowseOnlyNotice), matching: said),
            findsOneWidget);
        expect(service.requests, isNot(contains(#cashOnDeliveryPlaceOrder)));
        expect(checkout.isLoading, isFalse);
      }, skip: !StorefrontConfig.enabled);
    }
  });

  // Whoever stops a market writes the reason in the panel, and the server sends it with the list of storefronts. The customer reads that
  // sentence on both screens, not the app's own standing notice. A build with storefronts off shows no notice at all: the last group.
  group('a storefront that stopped selling for a reason the server gave', () {
    const Map<String, String> reasons = <String, String>{
      'en': 'The Emirates store is open for browsing until our licence renews.',
      'ar': 'متجر الإمارات متاح للتصفح فقط حتى تجديد الترخيص.',
    };

    for (final MapEntry<String, String> reason in reasons.entries) {
      final StorefrontCountry stopped = StorefrontCountry(
          code: 'AE',
          path: '/ae',
          currency: 'AED',
          sellable: false,
          stopMode: StorefrontCountry.browseOnlyMode,
          stopMessage: reason.value);

      testWidgets('the cart shows that reason in ${reason.key}',
          (WidgetTester tester) async {
        await ScreenHarness.open(tester,
            screen: const CartScreen(),
            customerOn: 'AE',
            listed: <StorefrontCountry>[stopped],
            storefrontsEnabled: true,
            locale: Locale(reason.key),
            providers: _cartProviders(_cartWithOneRow()));

        expect(find.text(reason.value), findsOneWidget);
        expect(find.text(words(reason.key, 'storefront_browse_only_notice')),
            findsNothing);
      });

      testWidgets('the checkout shows that reason in ${reason.key}',
          (WidgetTester tester) async {
        final CheckoutController checkout =
            CheckoutController(checkoutServiceInterface: _Checkout());
        await ScreenHarness.open(tester,
            screen: _checkoutOfOneRow,
            customerOn: 'AE',
            listed: <StorefrontCountry>[stopped],
            storefrontsEnabled: true,
            locale: Locale(reason.key),
            providers: _checkoutProviders(checkout));
        await _customerIsReadyToOrder(tester, checkout);

        expect(find.text(reason.value), findsOneWidget);
        expect(find.text(words(reason.key, 'storefront_browse_only_notice')),
            findsNothing);
        expect(
            tester
                .widget<CustomButton>(find.widgetWithText(
                    CustomButton, words(reason.key, 'proceed')))
                .onTap,
            isNull);
      });
    }
  }, skip: !StorefrontConfig.enabled);

  // The app can hold an answer older than the server's, so an order can still be sent to a market that has just stopped. Here it is sent
  // for real, through the button, the controller and the client, and the server itself refuses it.
  group('an order the server refuses because the storefront may not sell', () {
    // These wait in real time, so a picture of the basket gets as far as asking the phone for its folder. A slow computer reached the
    // question before the test was over and a quick one did not, which made the same code pass and fail in turn.
    late Directory files;
    setUp(() async {
      files = await Directory.systemTemp.createTemp('an-order-refused-');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              (MethodCall _) async => files.path);
    });
    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'), null);
      await files.delete(recursive: true);
    });

    const Map<String, String> refusals = <String, String>{
      'en': 'This storefront is not open for checkout yet.',
      'ar': 'هذا المتجر غير متاح للشراء حتى الآن.',
    };
    final Map<String, void Function(CheckoutController)> methods =
        <String, void Function(CheckoutController)>{
      'cash on delivery': (CheckoutController checkout) =>
          checkout.setOfflineChecked('cod'),
      'a card': (CheckoutController checkout) =>
          checkout.setDigitalPaymentMethodName(0, 'gateway'),
    };

    for (final MapEntry<String, String> refusal in refusals.entries) {
      methods
          .forEach((String method, void Function(CheckoutController) choose) {
        testWidgets(
            'paid by $method, shows the server\'s sentence in ${refusal.key} and stops waiting',
            (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final _RefusingServer server = _RefusingServer(refusal.value);
          final CheckoutController checkout = CheckoutController(
              checkoutServiceInterface: CheckoutService(
                  checkoutRepositoryInterface: CheckoutRepository(
                      dioClient: DioClient(
            'https://shop.test',
            Dio()..httpClientAdapter = server,
            loggingInterceptor: LoggingInterceptor(),
            sharedPreferences: await SharedPreferences.getInstance(),
          ))));

          await tester.runAsync(() async {
            await ScreenHarness.open(tester,
                screen: _checkoutOfOneRow,
                customerOn: 'AE',
                listed: const <StorefrontCountry>[_sellingEmirates],
                storefrontsEnabled: true,
                config: _configWithOneGateway(),
                locale: Locale(refusal.key),
                providers: _checkoutProviders(checkout));
            await _customerIsReadyToOrder(tester, checkout);
            choose(checkout);
            await tester.pump();

            await tester.tap(find.widgetWithText(
                CustomButton, words(refusal.key, 'proceed')));
            await tester.pump();
            for (int waited = 0;
                waited < 100 &&
                    (server.placements.isEmpty || checkout.isLoading);
                waited++) {
              await Future<void>.delayed(const Duration(milliseconds: 100));
            }
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(server.placements, hasLength(1));
          expect(find.text(refusal.value), findsOneWidget);
          expect(checkout.isLoading, isFalse);

          // The message takes itself down on a timer of its own.
          await tester.pump(const Duration(seconds: 3));
          await tester.pump(const Duration(seconds: 1));
        });
      });
    }
  });

  for (final language in const ['ar', 'en']) {
    testWidgets(
        'a checkout whose terms are not agreed to says so at a touch and sends nothing, $language',
        (WidgetTester tester) async {
      final service = _Checkout();
      final checkout = CheckoutController(checkoutServiceInterface: service);
      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          locale: Locale(language),
          providers: _checkoutProviders(checkout));
      await _customerIsReadyToOrder(tester, checkout);
      checkout
        ..setOfflineChecked('cod')
        ..toggleTermsCheck();
      await tester.pump(const Duration(milliseconds: 400));
      final button =
          find.widgetWithText(CustomButton, words(language, 'proceed'));
      final needed = find.text(words(language, 'agree_to_go_on'));
      expect(tester.widget<CustomButton>(button).onTap, isNull);
      expect(needed, findsNothing);

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(needed, findsOneWidget);
      expect(service.requests, isNot(contains(#cashOnDeliveryPlaceOrder)));

      checkout.toggleTermsCheck();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(needed, findsNothing);
      expect(tester.widget<CustomButton>(button).onTap, isNotNull);
    });
  }

  group('the screens of a build with storefronts off', () {
    testWidgets(
        'the cart shows no notice and Checkout is live, whatever the server said about the storefront the customer is on',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const CartScreen(),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[
            _stoppedSaudiArabia,
            _browseOnlyEmirates
          ],
          providers: _cartProviders(_cartWithOneRow()));

      final ThemeData theme = Theme.of(tester.element(find.byType(CartScreen)));

      expect(find.byType(StorefrontBrowseOnlyNotice), findsNothing);
      expect(find.text(notice), findsNothing);
      expect(_cartCheckoutButtonColour(tester), theme.primaryColor);
    });

    testWidgets(
        'the checkout shows no notice and its Proceed button is live, whatever the server said',
        (WidgetTester tester) async {
      final CheckoutController checkout =
          CheckoutController(checkoutServiceInterface: _Checkout());

      await ScreenHarness.open(tester,
          screen: const CheckoutScreen(
              cartList: <CartModel>[],
              discount: 0,
              tax: 0,
              totalOrderAmount: 20,
              shippingFee: 0,
              quantity: 2,
              hasPhysical: true),
          customerOn: 'AE',
          listed: const <StorefrontCountry>[
            _stoppedSaudiArabia,
            _browseOnlyEmirates
          ],
          providers: _checkoutProviders(checkout));
      await _customerIsReadyToOrder(tester, checkout);

      expect(find.byType(StorefrontBrowseOnlyNotice), findsNothing);
      expect(find.text(notice), findsNothing);
      expect(
          tester
              .widget<CustomButton>(
                  find.widgetWithText(CustomButton, words('en', 'proceed')))
              .onTap,
          isNotNull);
    });
  }, skip: StorefrontConfig.enabled);
}
