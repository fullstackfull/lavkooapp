import 'dart:async';
import 'package:dio/dio.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_catalog_models.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/features/address/domain/models/label_model.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/features/address/domain/services/address_service_interface.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/screens/checkout_screen.dart';
import 'package:syriapharmacy/features/checkout/widgets/address_in_the_page.dart';
import 'package:syriapharmacy/features/checkout/widgets/choose_payment_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/shipping_details_widget.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/domain/services/location_service_interface.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

class _Answering {
  dynamic noSuchMethodOf(Invocation invocation) => answeredWithNothing();
}

class _Cart implements CartServiceInterface {
  @override
  Future<dynamic> getCartList({String? couponCode}) async =>
      answered(const <dynamic>[]);

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Shipping extends _Answering implements ShippingServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => noSuchMethodOf(invocation);
}

/// A coupon that takes five off the order.
class _Coupons extends _Answering implements CouponServiceInterface {
  @override
  Future<dynamic> get(String coupon) async =>
      answered(<String, dynamic>{'coupon_discount': 5});

  @override
  dynamic noSuchMethod(Invocation invocation) => noSuchMethodOf(invocation);
}

class _Places extends _Answering implements LocationServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => noSuchMethodOf(invocation);
}

/// The till: what was ordered, and how. It answers without an order, so that the page stays where it can be looked at.
class _Till implements CheckoutServiceInterface {
  final List<({String? address, String? bill, double? change})> byCash = [];

  /// What the shop answers to how a basket may be paid, and the addresses it was asked for.
  Future<Map<String, dynamic>> Function()? howToPay;
  final List<String?> askedFor = [];

  String paymentStands = 'waiting';

  /// What a start through a gateway is answered with, and what was sent with each.
  Map<String, dynamic> refusal = const {'message': 'no'};
  final List<(String?, String?)> started = [];
  final List<String?> withThePlan = [];

  /// What the shop says of the plans of a way, and for which way and sum it was asked.
  Future<Object?> Function()? plansAre;
  final List<(String, String?)> askedForPlansOf = [];

  @override
  Future<dynamic> plansOf(String way,
      {String? paymentSeen, String? addressId, String? couponCode}) async {
    askedForPlansOf.add((way, paymentSeen));
    return answered(await plansAre!());
  }

  @override
  Future<dynamic> waysToPay(
      {String? addressId,
      String? couponCode,
      String? orderId,
      bool isForTheWallet = false}) async {
    askedFor.add(addressId);
    return answered(await howToPay!());
  }

  @override
  Future<dynamic> stateOfPayment(String paymentId) async =>
      answered(<String, dynamic>{'state': paymentStands});

  @override
  Future<dynamic> digitalPaymentPlaceOrder(
      String? orderNote,
      String? customerId,
      String? addressId,
      String? billingAddressId,
      String? couponCode,
      String? couponDiscount,
      String? paymentMethod,
      bool? isCheckCreateAccount,
      String? password,
      {String? acceptedDocuments,
      Map<String, String> marketingConsent = const <String, String>{},
      String? paymentSeen,
      String? paymentPlan}) async {
    started.add((paymentMethod, paymentSeen));
    withThePlan.add(paymentPlan);
    return ApiResponseModel<Response<dynamic>>.withError('no',
        responseValue: Response<dynamic>(
            requestOptions: RequestOptions(), statusCode: 403, data: refusal));
  }

  @override
  Future<dynamic> getReferralAmount(String? amount) async =>
      answered(<String, dynamic>{'amount': 0});

  @override
  Future<dynamic> cashOnDeliveryPlaceOrder({
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    bool? isCheckCreateAccount,
    String? password,
    double? cashChangeAmount,
    String? currentCurrencyCode,
    String? idempotencyKey,
    String? acceptedDocuments,
    Map<String, String> marketingConsent = const <String, String>{},
  }) async {
    byCash.add(
        (address: addressID, bill: billingAddressId, change: cashChangeAmount));

    return answered(const <String, dynamic>{});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// The customer's addresses as the shop keeps them, the newest first.
class _Addresses implements AddressServiceInterface {
  _Addresses(this.saved);

  final List<AddressModel> saved;
  final List<AddressModel> added = [];

  @override
  Future<dynamic> getList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async =>
      [...saved];

  @override
  Future<dynamic> add(dynamic address) async {
    final written = address as AddressModel;
    added.add(written);
    saved.insert(
        0,
        AddressModel(
            id: 100 + added.length,
            contactPersonName: written.contactPersonName,
            address: written.address,
            phone: written.phone));

    return answered(const <String, dynamic>{'message': 'kept'});
  }

  @override
  List<LabelAsModel> getAddressType() =>
      [LabelAsModel('home', 'home.png'), LabelAsModel('office', 'office.png')];

  @override
  Future<List<AddressRegionModel>> getAddressRegions() async => const [];

  @override
  Future<List<AddressCityModel>> getAddressCities({int? regionId}) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// The places of Iraq as this shop holds them: one invented governorate with one district.
class _PlacesOfTheShop implements AddressPlacesSource {
  @override
  Future<List<DeliveryCountry>> countries() async => DeliveryCountry.listFrom({
        'countries': [
          {'code': 'IQ', 'name': 'Iraq', 'name_en': 'Iraq'}
        ]
      });

  @override
  Future<AddressFormOfACountry> form(String country) async =>
      AddressFormOfACountry.fromJson({
        'levels': [
          {'level': 'region', 'label': 'Governorate'},
          {'level': 'city', 'label': 'Town'},
        ],
        'has_places': true,
        'fields': const {
          'national_address': {'state': 'hidden'}
        },
      });

  @override
  Future<AddressPlacePage> places(
          {required String country,
          int? parentId,
          String? level,
          String words = '',
          String? after}) async =>
      AddressPlacePage.fromJson({
        'places': [
          {
            'id': 77,
            'level': 'city',
            'name': 'Sample Town',
            'path': [
              {'id': 1000000005, 'level': 'region', 'name': 'Sample Province'}
            ],
            'region_id': 5,
            'city_id': 77,
            'has_children': false,
          }
        ]
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Profile implements ProfileServiceInterface {
  @override
  Future<dynamic> getProfileInfo() async => answered(const <String, dynamic>{
        'id': 1,
        'f_name': 'زينب',
        'l_name': 'الكرخي',
        'phone': '+9647701234567',
        'email': 'zainab@example.com',
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Door implements AuthServiceInterface {
  _Door({required this.isOpen});

  final bool isOpen;

  @override
  bool isLoggedIn() => isOpen;

  @override
  String? getGuestIdToken() => 'guest-7';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Where the shop has it switched on, an order is made on one page: the address is written there or taken from the saved ones, the ways to pay lie open with cash
/// chosen, and one button keeps the address, chooses it and sends the order.
///
///   flutter test test/an_order_is_made_on_one_page_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// What the panel of the shop says, whatever the app was built with.
  Future<void> theShopSells({bool? inSeveralCountries}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (inSeveralCountries != null)
        AppConstants.sellsInSeveralCountries: inSeveralCountries
    });
    StorefrontConfig.openWith(await SharedPreferences.getInstance());
  }

  setUp(() => theShopSells(inSeveralCountries: false));
  tearDown(theShopSells);

  late _Till till;
  late _Addresses addresses;
  late CheckoutController checkout;

  Future<void> open(
    WidgetTester tester, {
    List<AddressModel> saved = const [],
    bool isGuest = false,
    bool hasPhysical = true,
    bool takesCash = true,
    List<PayLaterMethod> payLater = const [],
    bool isOnOnePage = true,
    Future<Map<String, dynamic>> Function()? howToPay,
    bool offersPlaces = false,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    till = _Till()..howToPay = howToPay;
    addresses = _Addresses([...saved]);
    checkout = CheckoutController(checkoutServiceInterface: till);

    await ScreenHarness.open(tester,
        screenSize: const Size(600, 3200),
        config: shopConfig(systemTaxIncludeStatus: 1)
          ..countryCode = 'IQ'
          ..offersPlaces = offersPlaces
          ..capabilities = Capabilities.fromConfig({
            'capabilities': {
              'version': 1,
              'customers': {Capabilities.orderOnOnePage: isOnOnePage},
            },
          })
          ..cashOnDelivery = takesCash
          ..asksForTheWaysToPay = howToPay != null
          ..digitalPayment = true
          ..paymentMethodImagePath = 'https://shop.example/gateway'
          ..paymentMethods = <PaymentMethods>[
            PaymentMethods.fromJson(<String, dynamic>{
              'key_name': 'paymob',
              'additional_datas': <String, dynamic>{
                'gateway_title': 'By card',
                'gateway_image': 'card.png',
              },
            }),
          ]
          ..storefrontPayLaterMethods = payLater,
        screen: CheckoutScreen(
            cartList: const <CartModel>[],
            discount: 0,
            tax: 0,
            totalOrderAmount: 20,
            shippingFee: 1,
            quantity: 2,
            onlyDigital: !hasPhysical,
            hasPhysical: hasPhysical),
        providers: <SingleChildWidget>[
          Provider<AddressPlacesSource>.value(value: _PlacesOfTheShop()),
          ChangeNotifierProvider<CartController>.value(
              value: CartController(cartServiceInterface: _Cart())),
          ChangeNotifierProvider<ShippingController>.value(
              value: ShippingController(shippingServiceInterface: _Shipping())),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(
                  authServiceInterface: _Door(isOpen: !isGuest))),
          ChangeNotifierProvider<LocalizationController>.value(
              value: LocalizationController(
                  sharedPreferences: preferences, dioClient: null)),
          ChangeNotifierProvider<LocationController>.value(
              value: LocationController(locationServiceInterface: _Places())),
          ChangeNotifierProvider<CheckoutController>.value(value: checkout),
          ChangeNotifierProvider<CouponController>.value(
              value: CouponController(couponRepo: _Coupons())),
          ChangeNotifierProvider<AddressController>.value(
              value: AddressController(addressServiceInterface: addresses)),
          ChangeNotifierProvider<ProfileController>.value(
              value: ProfileController(profileServiceInterface: _Profile())),
        ]);
    checkout.toggleTermsCheck();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder field(String key) => find.ancestor(
      of: find.textContaining(words('en', key)),
      matching: find.byType(CustomTextFieldWidget));

  Future<void> write(WidgetTester tester, String key, String text) async {
    final input =
        find.descendant(of: field(key).first, matching: find.byType(TextField));
    await tester.enterText(input, text);
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.descendant(
        of: find.byType(CustomButton),
        matching: find.text(words('en', 'proceed'))));
    for (var turn = 0; turn < 6; turn++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> writeTheWholeAddress(WidgetTester tester) async {
    await write(tester, 'first_name', 'Zainab');
    await write(tester, 'phone', '07701234567');
    await write(tester, 'email', 'zainab@example.com');
    await write(tester, 'city', 'Baghdad');
    await write(tester, 'area_street_and_landmark', 'Karrada Dakhil');
  }

  final home = AddressModel(
      id: 12, contactPersonName: 'Zainab', address: 'Karrada', city: 'Baghdad');

  testWidgets('where the shop has it off, address and payment have their pages',
      (tester) async {
    await open(tester, saved: [home], isOnOnePage: false);

    expect(find.byType(AddressInThePage), findsNothing);
    expect(find.byType(ShippingDetailsWidget), findsOneWidget);
    expect(find.byType(ChoosePaymentWidget), findsOneWidget);
    expect(find.byType(ChangeAmountField), findsNothing);
    expect(checkout.isCODChecked, isFalse);
  });

  testWidgets(
      'where the shop serves its places, the address is kept with theirs',
      (tester) async {
    await open(tester, offersPlaces: true);
    await tester.pump(const Duration(milliseconds: 400));

    expect(field('city'), findsNothing);
    await write(tester, 'first_name', 'Zainab');
    await write(tester, 'phone', '07701234567');
    await write(tester, 'area_street_and_landmark', 'Sample Street');
    await confirm(tester);
    expect(addresses.added, isEmpty, reason: 'no place was chosen yet');

    await tester.tap(find.text(words('en', 'find_your_area')),
        warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField).last, 'Sample');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Sample Town'));
    await tester.pump(const Duration(seconds: 1));
    await confirm(tester);

    final kept = addresses.added.single;
    expect((kept.country, kept.regionId, kept.cityId, kept.city),
        ('Iraq', 5, 77, 'Sample Town'));
  });

  testWidgets('a customer with an address has only to confirm', (tester) async {
    await open(tester, saved: [home, AddressModel(id: 11, address: 'Mansour')]);

    expect(checkout.addressIndex, 0);
    expect(checkout.isCODChecked, isTrue);
    expect(find.byType(ChangeAmountField), findsOneWidget);

    await confirm(tester);

    expect(till.byCash, [(address: '12', bill: '12', change: null)]);
    expect(addresses.added, isEmpty);
  });

  testWidgets(
      'a guest writes the address there, and one button keeps it and orders',
      (tester) async {
    await open(tester, isGuest: true);
    expect(find.byType(ShippingDetailsWidget), findsNothing);

    await writeTheWholeAddress(tester);
    await tester.enterText(
        find.descendant(
            of: find.byType(ChangeAmountField),
            matching: find.byType(TextField)),
        '50');
    await confirm(tester);

    final kept = addresses.added.single;
    expect(kept.contactPersonName, 'Zainab');
    expect(kept.phone, '+9647701234567',
        reason: 'the zero dialled at home has no place after the code');
    expect(kept.city, 'Baghdad');
    expect(kept.address, 'Karrada Dakhil');
    expect(kept.email, 'zainab@example.com');
    expect(kept.guestId, 'guest-7');
    expect(till.byCash, [(address: '101', bill: '101', change: 50.0)]);

    // The order did not go through: the address is there by now and is not kept a second time.
    expect(find.byType(ShippingDetailsWidget), findsOneWidget);
    await confirm(tester);
    expect(addresses.added, hasLength(1));
    expect(till.byCash, hasLength(2));
  });

  testWidgets('the shop fills in what it knows of a customer', (tester) async {
    await open(tester);

    expect(find.text('زينب'), findsOneWidget);
    expect(find.text('الكرخي'), findsOneWidget);
    expect(find.text('7701234567'), findsOneWidget);
    expect(field('email'), findsNothing);
  });

  testWidgets('nothing is kept and nothing is ordered while a field is missing',
      (tester) async {
    await open(tester, isGuest: true);
    await write(tester, 'first_name', 'Zainab');
    await confirm(tester);

    expect(find.text(words('en', 'city_is_required')), findsOneWidget);
    expect(addresses.added, isEmpty);
    expect(till.byCash, isEmpty);
  });

  testWidgets('a customer goes from a saved address to a new one and back',
      (tester) async {
    await open(tester, saved: [home]);

    await tester.tap(find.text(words('en', 'add_new_address')));
    await tester.pump();
    expect(find.byType(ShippingDetailsWidget), findsNothing);
    await write(tester, 'area_street_and_landmark', 'Adhamiya');

    await tester.tap(find.text(words('en', 'use_a_saved_address')));
    await tester.pump();
    expect(find.byType(ShippingDetailsWidget), findsOneWidget);

    await tester.tap(find.text(words('en', 'add_new_address')));
    await tester.pump();
    expect(find.text('Adhamiya'), findsOneWidget);
  });

  testWidgets('an order that ships nothing has the same address, for its bill',
      (tester) async {
    await open(tester, saved: [home], hasPhysical: false, takesCash: false);

    expect(checkout.addressOfTheBill, 0);
    expect(find.text(words('en', 'billing_address')), findsOneWidget);
    expect(checkout.isCODChecked, isFalse,
        reason: 'nothing is handed over at the door');
  });

  testWidgets('without a way to pay nothing is kept, and the customer is told',
      (tester) async {
    await open(tester, isGuest: true, takesCash: false);
    await writeTheWholeAddress(tester);
    await confirm(tester);

    expect(find.text(words('en', 'needed_for_the_order')), findsOneWidget);
    expect(addresses.added, isEmpty);

    await tester.tap(find.text('By card'));
    await tester.pump();
    expect(find.text(words('en', 'needed_for_the_order')), findsNothing);
    expect(checkout.selectedDigitalPaymentMethodName, 'paymob');
  });

  /// The order of these pages comes to 21 dollars, which is 78.75 riyals to the shop the shared tests run as.
  PayLaterMethod later(String name, {required num from, num to = 500}) =>
      PayLaterMethod.fromJson(<String, dynamic>{
        'key_name': name,
        'additional_datas': <String, dynamic>{
          'gateway_title': name,
          'gateway_image': '$name.png',
        },
        'currency': 'SAR',
        'minimum': '$from',
        'maximum': '$to',
      });

  testWidgets('a way of paying later lies there for the orders it takes alone',
      (tester) async {
    await open(tester, saved: [
      home
    ], payLater: [
      later('tabby', from: 78.75),
      later('tamara', from: 78.76),
      later('another', from: 1, to: 78.74),
    ]);

    expect(find.text('By card'), findsOneWidget);
    expect(find.text('tabby'), findsOneWidget);
    expect(find.text('tamara'), findsNothing);
    expect(find.text('another'), findsNothing);
  });

  testWidgets('one that stops taking the order is not what it is paid with',
      (tester) async {
    await open(tester, saved: [home], payLater: [later('tabby', from: 70)]);
    await tester.tap(find.text('tabby'));
    await tester.pump();
    expect(checkout.selectedDigitalPaymentMethodName, 'tabby');

    final page = tester.element(find.byType(CheckoutScreen));
    await page.read<CouponController>().applyCoupon(page, 'SAVE', 21);
    await tester.pump();
    expect(find.text('tabby'), findsNothing);

    await confirm(tester);
    expect(find.text(words('en', 'needed_for_the_order')), findsOneWidget);
    expect(till.byCash, isEmpty);
  });

  testWidgets('cash stays chosen when it is pressed again', (tester) async {
    await open(tester, saved: [home]);
    await tester.tap(find.byIcon(Icons.payments_outlined).last);
    await tester.pump();

    expect(checkout.isCODChecked, isTrue);
    expect(find.byType(ChangeAmountField), findsOneWidget);
  });

  testWidgets(
      'where the shop sells in several countries, what an order to a new address costs is read first',
      (tester) async {
    await theShopSells(inSeveralCountries: true);
    await open(tester, isGuest: true);
    await writeTheWholeAddress(tester);

    await confirm(tester);
    expect(addresses.added, hasLength(1));
    expect(till.byCash, isEmpty);
    expect(find.byType(AddressInThePage), findsOneWidget);

    await confirm(tester);
    expect(till.byCash, hasLength(1));
  });

  group('where the shop decides how a basket is paid', () {
    Map<String, dynamic> way(String key, {bool isDefault = false}) =>
        <String, dynamic>{
          'key_name': key,
          'additional_datas': <String, dynamic>{
            'gateway_title': 'The $key',
            'gateway_image': '',
          },
          'is_default': isDefault,
        };
    Map<String, dynamic> told(List<Map<String, dynamic>> ways,
            {bool isBeingPaid = false}) =>
        <String, dynamic>{
          'seen': 'ZZ:ZZD:21.000',
          'methods': ways,
          'in_order': <String>[for (final row in ways) '${row['key_name']}'],
          'is_being_paid': isBeingPaid,
          'open_payment': isBeingPaid
              ? <String, dynamic>{
                  'payment_id': 'p-1',
                  'amount': '21.000',
                  'currency': 'ZZD',
                }
              : null,
        };

    testWidgets(
        'its ways stand there with its own marked, and cash it left out is gone',
        (tester) async {
      await open(tester,
          saved: [home],
          howToPay: () async => told([
                way('zigzag_pay'),
                way('other_pay', isDefault: true),
              ]));
      await tester.pump();

      expect(find.text('The zigzag_pay'), findsOneWidget);
      expect(find.text('By card'), findsNothing);
      expect(find.text(words('en', 'cash_on_delivery')), findsNothing);
      expect(checkout.isCODChecked, isFalse);
      expect(checkout.selectedDigitalPaymentMethodName, 'other_pay');
      expect(till.askedFor.last, '12');
    });

    testWidgets(
        'a right choice stands when the list is read anew, and only a wrong one goes',
        (tester) async {
      var ways = [way('other_pay', isDefault: true), way('zigzag_pay')];
      await open(tester, saved: [home], howToPay: () async => told(ways));
      await tester.pump();
      await tester.tap(find.text('The zigzag_pay'));
      await tester.pump();

      ways = [
        way('zigzag_pay'),
        way('third_pay'),
        way('other_pay', isDefault: true)
      ];
      await checkout.askHowToPay();
      expect((
        checkout.selectedDigitalPaymentMethodName,
        checkout.paymentMethodIndex
      ), (
        'zigzag_pay',
        0
      ));

      ways = [way('third_pay'), way('other_pay', isDefault: true)];
      await checkout.askHowToPay();
      expect((
        checkout.selectedDigitalPaymentMethodName,
        checkout.paymentMethodIndex
      ), (
        'other_pay',
        1
      ));
    });

    testWidgets('on a slow network the answer to an older question is not read',
        (tester) async {
      await open(tester,
          saved: [home], howToPay: () async => told([way('zigzag_pay')]));
      final slow = Completer<Map<String, dynamic>>();
      till.howToPay = () => slow.future;
      final older = checkout.askHowToPay();
      till.howToPay = () async => told([way('other_pay')]);
      await checkout.askHowToPay();
      slow.complete(told([way('zigzag_pay')]));
      await older;

      expect(checkout.waysOfTheBasket!.inOrder, ['other_pay']);
    });

    testWidgets(
        'nothing starts before the e-mail address the shop asks for is written',
        (tester) async {
      await open(tester,
          saved: [home],
          howToPay: () async => <String, dynamic>{
                ...told([way('zigzag_pay', isDefault: true)]),
                'customer_email': <String, dynamic>{'for_every_way': true},
              });
      await tester.pump();
      await confirm(tester);

      expect(till.started, isEmpty);
      expect(find.text(words('en', 'email_is_required')), findsWidgets);

      await write(tester, 'your_email_address', 'zainab@example.com');
      await confirm(tester);
      expect(till.started, hasLength(1));
      expect(checkout.emailToSend, 'zainab@example.com');
    });

    group('a company that lends', () {
      Map<String, dynamic> lender() => <String, dynamic>{
            ...way('pay_later:zigzag'),
            'has_plans': true,
          };
      Map<String, dynamic> plan(String number, {String? terms}) =>
          <String, dynamic>{
            'chosen_by': '$number~mark',
            'line': '$number payments',
            'total': <String, dynamic>{'text': 'ZZD 21.000'},
            'fees_line': 'No fees',
            'terms_url': terms,
          };
      Future<Object?> plans() async => <String, dynamic>{
            'plans': [plan('4', terms: 'https://z.example/terms'), plan('6')]
          };
      Future<void> chooseIt(WidgetTester tester) async {
        await tester.tap(find.text('The pay_later:zigzag'));
        await tester.pump();
        await tester.pump();
      }

      testWidgets(
          'is not paid with before one of its plans is chosen, and that one goes with the payment',
          (tester) async {
        await open(tester,
            saved: [home],
            howToPay: () async => told([way('zigzag_pay'), lender()]));
        till.plansAre = plans;
        await tester.pump();
        expect(till.askedForPlansOf, isEmpty, reason: 'nobody chose it yet');

        await chooseIt(tester);
        expect(till.askedForPlansOf, [('pay_later:zigzag', 'ZZ:ZZD:21.000')]);
        expect(find.text('4 payments'), findsOneWidget);
        expect(find.textContaining('No fees'), findsNWidgets(2));
        expect(
            find.text(words('en', 'pay_plan_read_the_terms')), findsOneWidget);
        await confirm(tester);
        expect(till.started, isEmpty);
        expect(find.text(words('en', 'choose_the_plan_you_pay_by')),
            findsNWidgets(2));
        await tester.pump(const Duration(seconds: 5));

        await tester.tap(find.text('6 payments'));
        await tester.pump();
        await confirm(tester);
        expect(till.withThePlan, ['6~mark']);

        await tester.pump();
        expect(checkout.plansOfTheWay.chosen, isNull,
            reason: 'the shop refused it');
        expect(till.askedForPlansOf, hasLength(2));
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('lets its plan go with another way and with another sum',
          (tester) async {
        var sum = '21.000';
        await open(tester,
            saved: [home],
            howToPay: () async => <String, dynamic>{
                  ...told([way('zigzag_pay'), lender()]),
                  'seen': 'ZZ:ZZD:$sum'
                });
        till.plansAre = plans;
        await tester.pump();
        await chooseIt(tester);
        await tester.tap(find.text('6 payments'));
        await tester.pump();
        await checkout.askHowToPay();
        expect(checkout.plansOfTheWay.chosen, isNotNull,
            reason: 'the same sum keeps it');

        sum = '19.000';
        await checkout.askHowToPay();
        await tester.pump();
        expect(checkout.plansOfTheWay.chosen, isNull);
        expect(
            till.askedForPlansOf.last, ('pay_later:zigzag', 'ZZ:ZZD:19.000'));

        await tester.tap(find.text('The zigzag_pay'));
        await tester.pump();
        expect(find.text('6 payments'), findsNothing);
        await confirm(tester);
        expect(till.withThePlan, [null]);
      });

      for (final (String why, Object? said) in <(String, Object?)>[
        ('without plans', <String, dynamic>{'plans': <dynamic>[]}),
        ('without an answer', null)
      ]) {
        testWidgets('$why is paid with on its own page', (tester) async {
          await open(tester,
              saved: [home], howToPay: () async => told([lender()]));
          till.plansAre = () async => said;
          await tester.pump();
          await chooseIt(tester);
          expect(find.text(words('en', 'choose_the_plan_you_pay_by')),
              findsNothing);
          await confirm(tester);
          expect(till.started.single.$1, 'pay_later:zigzag');
          expect(till.withThePlan, [null]);
          await tester.pump(const Duration(seconds: 5));
        });
      }

      testWidgets('is waited for where the customer is quicker',
          (tester) async {
        await open(tester,
            saved: [home], howToPay: () async => told([lender()]));
        final answer = Completer<Object?>();
        till.plansAre = () => answer.future;
        await tester.pump();
        await chooseIt(tester);
        expect(find.byType(LavkooBones), findsOneWidget);
        await confirm(tester);
        expect(till.started, isEmpty);

        answer.complete(await plans());
        await tester.pump();
        await tester.pump();
        expect(till.started, isEmpty, reason: 'there is something to choose');
        expect(find.text('4 payments'), findsOneWidget);
        await tester.pump(const Duration(seconds: 15));
      });
    });

    testWidgets('no way to pay is said, and nothing else stands in for it',
        (tester) async {
      await open(tester, saved: [home], howToPay: () async => told([]));
      await tester.pump();

      expect(find.text(words('en', 'no_payment_method_available_right_now')),
          findsOneWidget);
      expect(find.text('By card'), findsNothing);
      await confirm(tester);
      expect(till.byCash, isEmpty);
      expect(till.started, isEmpty);
    });

    testWidgets(
        'an old choice is refused with what there is now, and nothing is paid',
        (tester) async {
      var ways = [way('zigzag_pay', isDefault: true)];
      await open(tester, saved: [home], howToPay: () async => told(ways));
      await tester.pump();
      ways = [way('other_pay')];
      till.refusal = <String, dynamic>{
        'message': 'This way is not available',
        'errors': [
          {'code': 'payment-method', 'message': 'This way is not available'}
        ],
        'methods_available_now': ways,
      };
      await confirm(tester);

      expect(till.started, [('zigzag_pay', 'ZZ:ZZD:21.000')]);
      expect(find.text('The other_pay'), findsOneWidget);
      expect(find.text('The zigzag_pay'), findsNothing);
      expect(checkout.paymentMethodIndex, -1);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets(
        'a payment that is undecided is waited for, and the page opens again when it failed',
        (tester) async {
      var isBeingPaid = true;
      await open(tester,
          saved: [home],
          howToPay: () async => isBeingPaid
              ? told([], isBeingPaid: true)
              : told([way('zigzag_pay')]));
      await tester.pump();

      expect(find.byType(OpenPaymentNotice), findsOneWidget);
      expect(find.textContaining('21.000'), findsOneWidget);
      await confirm(tester);
      expect(till.started, isEmpty);
      expect(till.byCash, isEmpty);

      isBeingPaid = false;
      till.paymentStands = 'not_paid';
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byType(OpenPaymentNotice), findsNothing);
      expect(find.text('The zigzag_pay'), findsOneWidget);
    });
  });
}
