import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/way_of_delivery.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/widgets/how_it_is_brought.dart';

import 'app_screen_harness.dart';

/// Two invented carriers; no company gave any of it.
class _Till implements CheckoutServiceInterface {
  final List<String> asked = <String>[];
  final List<(String, String, int, String?)> told =
      <(String, String, int, String?)>[];
  Object? answer = <String, dynamic>{
    'parts': [
      {
        'cart_group_id': 'group-1',
        'ways': [
          {
            'id': 7,
            'name': 'ناقل تجريبي',
            'time': '1 to 3 Working Days',
            'promised_on': null,
            'order_before': null,
            'customer_collects': false,
            'takes_cash': false,
            'points': <dynamic>[],
            'is_chosen': false
          },
          {
            'id': 9,
            'name': 'Sample Carrier',
            'time': '',
            'promised_on': '2027-01-08',
            'customer_collects': true,
            'takes_cash': true,
            'points': [
              {
                'name': 'Sample Point',
                'address': 'Example Street 1',
                'hours': '9 - 21'
              }
            ],
            'is_chosen': false
          },
        ],
        'times': [
          {
            'day': '2027-01-08',
            'from': '10:00',
            'to': '12:00',
            'key': 'morning',
            'is_chosen': false
          }
        ],
      }
    ]
  };
  bool takesIt = true;

  @override
  Future<dynamic> waysOfDelivery(String addressId) async {
    asked.add(addressId);
    return answered(answer);
  }

  @override
  Future<dynamic> chooseWayOfDelivery(String addressId,
      {required String cartGroupId, required int wayId, String? time}) async {
    told.add((addressId, cartGroupId, wayId, time));
    return takesIt
        ? answered(const <String, dynamic>{'message': 'kept'})
        : ApiResponseModel<Response<dynamic>>.withError('gone',
            responseValue: Response<dynamic>(
                requestOptions: RequestOptions(), statusCode: 409));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

void main() {
  Future<CheckoutController> open(WidgetTester tester, _Till till,
      {String language = 'ar'}) async {
    final checkout = CheckoutController(checkoutServiceInterface: till);
    checkout.deliveryOfTheParts.lookAt('3', basket: '1x2');
    await ScreenHarness.open(tester,
        screenSize: const Size(320, 760),
        locale: Locale(language),
        screen: const Scaffold(
            body: SingleChildScrollView(child: HowItIsBrought(basket: []))),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<CheckoutController>.value(value: checkout)
        ]);
    await tester.pump();
    return checkout;
  }

  for (final String language in <String>['ar', 'en']) {
    testWidgets(
        'a carrier and a time are chosen on a small phone, in $language',
        (WidgetTester tester) async {
      final till = _Till();
      final checkout = await open(tester, till, language: language);
      final part = checkout.deliveryOfTheParts.parts.single;

      expect(tester.takeException(), isNull);
      expect(find.byType(LavkooChoice), findsNWidgets(3));
      expect(checkout.deliveryOfTheParts.wayOf(part), 0,
          reason: 'nothing is chosen for the customer');
      expect(find.textContaining('{from}'), findsNothing);

      await tester.tap(find.text('Sample Carrier'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(till.told, [('3', 'group-1', 9, null)]);

      await tester.tap(find.byType(ExpansionTile).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(LavkooChoice).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(LavkooChoice).last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(till.told.last, ('3', 'group-1', 9, 'morning'));
      expect(checkout.deliveryOfTheParts.timeOf(part), 'morning');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a way the shop took back is said, and nothing stays chosen',
      (WidgetTester tester) async {
    final till = _Till()..takesIt = false;
    final checkout = await open(tester, till);
    await tester.tap(find.text('Sample Carrier'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(checkout.deliveryOfTheParts.isNotOfferedAnyMore, isTrue);
    expect(
        checkout.deliveryOfTheParts
            .wayOf(checkout.deliveryOfTheParts.parts.single),
        0);
    expect(till.asked, ['3', '3']);
  });

  testWidgets('nothing stands where the shop offers nothing',
      (WidgetTester tester) async {
    for (final Object? none in <Object?>[
      const {'parts': <dynamic>[]},
      null,
      'no',
      const {
        'parts': [
          {'ways': <dynamic>[]}
        ]
      }
    ]) {
      expect(PartToBring.listOf(none), isEmpty);
    }
    await open(tester,
        _Till()..answer = const <String, dynamic>{'parts': <dynamic>[]});
    expect(find.byType(LavkooChoice), findsNothing);
  });

  test(
      'another address or another basket is another question, and the same is asked once',
      () async {
    final till = _Till();
    final delivery =
        CheckoutController(checkoutServiceInterface: till).deliveryOfTheParts;
    delivery.lookAt(null, basket: '1x2');
    delivery.lookAt('3', basket: '1x2');
    delivery.lookAt('3', basket: '1x2');
    delivery.lookAt('4', basket: '1x2');
    delivery.lookAt('4', basket: '1x3');
    await Future<void>.delayed(Duration.zero);
    expect(till.asked, ['3', '4', '4']);
  });
}
