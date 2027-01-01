import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

import 'app_screen_harness.dart';

/// A row as `GET /api/v1/payment-options` and the config write it (`TheAppIsToldWhatIsDecidedTest` of the server).
Map<String, dynamic> way(String key,
        {bool isDefault = false, String image = '', String? logo}) =>
    <String, dynamic>{
      'key_name': key,
      'additional_datas': <String, dynamic>{
        'gateway_title': 'The $key',
        'gateway_image': image,
      },
      'logo_url': logo,
      'kinds': <String>['hosted_page'],
      'is_default': isDefault,
    };

Map<String, dynamic> answer(List<Map<String, dynamic>>? ways,
        {List<String>? inOrder,
        Map<String, dynamic>? open,
        bool isShut = false}) =>
    <String, dynamic>{
      'market': 'ZZ',
      'currency': 'ZZD',
      'amount': '12.500',
      'version': 7,
      'seen': 'ZZ:ZZD:12.500',
      'methods': ways,
      'in_order': inOrder,
      'open_payment': open,
      'is_being_paid': isShut,
    };

ConfigModel shop({Object? options}) => ConfigModel.fromJson(<String, dynamic>{
      'payment_methods': <Map<String, dynamic>>[way('old_pay')],
      'storefront_payment_methods': <Map<String, dynamic>>[way('old_pay')],
      if (options != null) 'payment_options': options,
    });

List<String?> keysOf(Iterable<PaymentMethods> ways) =>
    ways.map((PaymentMethods way) => way.keyName).toList();

void main() {
  group('what the shop answered', () {
    test('an old server says nothing of it, and the lists of the config stand',
        () {
      final ConfigModel config = shop();

      expect(config.asksForTheWaysToPay, isFalse);
      expect(keysOf(config.checkoutPaymentMethods), <String>['old_pay']);
      expect(config.letsTheBasketPayBy(PaymentOptions.cash), isTrue);
    });

    test(
        'its ways are the whole list, in its order, for a country and a '
        'gateway this app has never heard of', () {
      final ConfigModel config =
          shop(options: <String, dynamic>{'url': 'x', 'version': 7});
      config.waysOfTheBasket =
          PaymentOptions.fromJson(answer(<Map<String, dynamic>>[
        way('zigzag_pay'),
        way('cash_on_delivery'),
        way('other_pay', isDefault: true),
      ], inOrder: <String>[
        'zigzag_pay',
        'cash_on_delivery',
        'other_pay'
      ]));

      expect(config.asksForTheWaysToPay, isTrue);
      expect(keysOf(config.checkoutPaymentMethods),
          <String>['zigzag_pay', 'other_pay']);
      expect(config.waysOfTheBasket!.marked, 'other_pay');
      expect(config.letsTheBasketPayBy(PaymentOptions.cash), isTrue);
      expect(config.letsTheBasketPayBy(PaymentOptions.wallet), isFalse);
      expect(config.waysOfTheBasket!.seen, 'ZZ:ZZD:12.500');
    });

    test('an empty list is an answer and nothing else fills it', () {
      final ConfigModel config = shop()
        ..waysOfTheBasket = PaymentOptions.fromJson(
            answer(<Map<String, dynamic>>[], inOrder: <String>[]));

      expect(config.checkoutPaymentMethods, isEmpty);
      expect(config.letsTheBasketPayBy(PaymentOptions.cash), isFalse);
    });

    test('a market that is not asked says so with no list at all', () {
      final ConfigModel config = shop()
        ..waysOfTheBasket = PaymentOptions.fromJson(answer(null));

      expect(keysOf(config.checkoutPaymentMethods), <String>['old_pay']);
      expect(config.letsTheBasketPayBy(PaymentOptions.wallet), isTrue);
    });

    test('a refused start carries the ways there are now, and only such one',
        () {
      expect(
          keysOf(PaymentOptions.ofARefusal(<String, dynamic>{
            'methods_available_now': <Map<String, dynamic>>[way('zigzag_pay')]
          })!
              .methods!),
          <String>['zigzag_pay']);
      expect(PaymentOptions.ofARefusal(<String, dynamic>{'message': 'no'}),
          isNull);
      expect(PaymentOptions.ofARefusal('no'), isNull);
    });

    test('the payment that is open keeps the money and the shop it was made in',
        () {
      final PaymentOptions told =
          PaymentOptions.fromJson(answer(<Map<String, dynamic>>[],
              isShut: true,
              open: <String, dynamic>{
                'payment_id': 'p-1',
                'state': 'waiting',
                'amount': '250.00',
                'currency': 'EGP',
                'market': 'EG',
              }));

      expect(told.isBeingPaid, isTrue);
      expect((told.openPayment!.sum, told.openPayment!.currency),
          ('250.00', 'EGP'));
      expect(told.openPayment!.market, 'EG');
    });
  });

  for (final String language in <String>['ar', 'en']) {
    testWidgets(
        'the page stands in the order of the shop on a small phone, in $language',
        (WidgetTester tester) async {
      await ScreenHarness.open(
        tester,
        screenSize: const Size(320, 568),
        locale: Locale(language),
        screen: Scaffold(
          body: SingleChildScrollView(
            child: PaymentChoices(
              onCash: () {},
              onWallet: () {},
              online: <(int, PaymentMethods)>[
                (0, PaymentMethods.fromJson(way('zigzag_pay'))),
                (1, PaymentMethods.fromJson(way('other_pay'))),
              ],
              inOrder: const <String>[
                'other_pay',
                'cash_on_delivery',
                'zigzag_pay',
              ],
            ),
          ),
        ),
      );

      double heightOf(String said) => tester.getTopLeft(find.text(said)).dy;
      final String cash = words(language, 'cash_on_delivery');
      expect(heightOf('The other_pay'), lessThan(heightOf(cash)));
      expect(heightOf(cash), lessThan(heightOf('The zigzag_pay')));
      expect(find.text(words(language, 'pay_via_wallet')), findsNothing,
          reason: 'the shop did not name it');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a way without a mark stands by its name and asks for no picture',
      (WidgetTester tester) async {
    for (final Map<String, dynamic> marks in <Map<String, dynamic>>[
      <String, dynamic>{'logo_url': null},
      <String, dynamic>{'logo_url': ''},
    ]) {
      await ScreenHarness.open(tester,
          screen: Scaffold(
              body: GatewaySign(
                  PaymentMethods.fromJson(<String, dynamic>{
                    'key_name': 'zigzag_pay',
                    'additional_datas': <String, dynamic>{
                      'gateway_title': 'The zigzag_pay',
                      'gateway_image': '',
                    },
                    ...marks,
                  }),
                  imagePath: 'https://shop.example/payment')));

      expect(find.byType(CustomImageWidget), findsNothing);
      expect(find.byIcon(Icons.credit_card_rounded), findsOneWidget);
    }
  });

  for (final String language in <String>['ar', 'en']) {
    for (final bool isOfThis in <bool>[true, false]) {
      testWidgets(
          'an open payment fits a small phone in its own money, in $language, ${isOfThis ? 'for this basket' : 'for another'}',
          (WidgetTester tester) async {
        await ScreenHarness.open(
          tester,
          screenSize: const Size(320, 568),
          locale: Locale(language),
          screen: Scaffold(
            body: SingleChildScrollView(
              child: OpenPaymentNotice(
                OpenPayment.fromJson(const <String, dynamic>{
                  'payment_id': 'p-1',
                  'amount': '1234567.505',
                  'currency': 'ZZD',
                  'market': 'EG',
                })!,
                isOfThis: isOfThis,
                onDecided: (_) async {},
              ),
            ),
          ),
        );

        expect(find.textContaining('505'), findsOneWidget,
            reason: 'with the decimals the shop wrote it with');
        expect(find.textContaining(words(language, 'storefront_name_eg')),
            findsOneWidget);
        expect(find.byType(CustomButton),
            isOfThis ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
