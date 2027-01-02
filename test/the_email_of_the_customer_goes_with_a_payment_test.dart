import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/email_with_the_payment.dart';
import 'package:syriapharmacy/features/checkout/domain/models/email_asked.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/widgets/email_of_the_customer.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:syriapharmacy/features/wallet/widgets/add_fund_dialogue_widget.dart';

import 'app_screen_harness.dart';

Map<String, dynamic> way(String key, {List<String> kinds = const []}) =>
    <String, dynamic>{
      'key_name': key,
      'additional_datas': <String, dynamic>{
        'gateway_title': 'The $key',
        'gateway_image': '',
      },
      'kinds': kinds,
      'text': 'What $key means',
    };

class _Till implements CheckoutServiceInterface {
  Map<String, dynamic> told = const {};
  final List<bool> askedForTheWallet = [];

  @override
  Future<dynamic> waysToPay(
      {String? addressId,
      String? couponCode,
      String? orderId,
      bool isForTheWallet = false}) async {
    askedForTheWallet.add(isForTheWallet);
    return answered(told);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

class _Door implements AuthServiceInterface {
  @override
  bool isLoggedIn() => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// What was asked for with each start, as the repositories would send it.
class _Purse implements WalletServiceInterface {
  final List<(String, Map<String, String>)> started = [];

  @override
  Future<dynamic> addFundToWallet(String amount, String paymentMethod) async {
    started.add((paymentMethod, EmailWithThePayment.fields));
    return ApiResponseModel<Response<dynamic>>.withError('no',
        responseValue: Response<dynamic>(
            requestOptions: RequestOptions(), statusCode: 403));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

void main() {
  Map<String, dynamic> asked(
          {bool forEveryWay = false,
          List<String> gateways = const [],
          String? known}) =>
      <String, dynamic>{
        'for_every_way': forEveryWay,
        'gateways': gateways,
        'known': known,
      };

  test('the shop says which ways need it, and an older one says nothing', () {
    EmailAsked? of(Object? told) =>
        PaymentOptions.fromJson(<String, dynamic>{'customer_email': told})
            .email;

    expect(of(null), isNull);
    expect(of(asked(forEveryWay: true))!.isFor(null), isTrue);
    final EmailAsked some = of(asked(gateways: ['zigzag_pay']))!;
    expect(some.isFor('zigzag_pay'), isTrue);
    expect(some.isFor('cash_on_delivery'), isFalse);
    expect(some.isFor(null), isFalse);
  });

  test('what is written is looked over, and the shop has the last word', () {
    expect(EmailAsked.faultOf(''), 'email_is_required');
    expect(EmailAsked.faultOf('mona@'), 'enter_valid_email_address');
    expect(EmailAsked.faultOf('mona@my-shop.example.com'), isNull);
  });

  late _Till till;
  late _Purse purse;
  late CheckoutController checkout;

  Future<void> open(WidgetTester tester, Widget screen,
      {Map<String, dynamic>? told,
      String language = 'en',
      Size size = const Size(320, 568)}) async {
    till = _Till()..told = told ?? const {};
    purse = _Purse();
    checkout = CheckoutController(checkoutServiceInterface: till);
    await ScreenHarness.open(tester,
        screenSize: size,
        locale: Locale(language),
        config: shopConfig()
          ..asksForTheWaysToPay = told != null
          ..paymentMethods = <PaymentMethods>[
            PaymentMethods.fromJson(way('old_pay')),
          ],
        screen: Scaffold(body: screen),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<CheckoutController>.value(value: checkout),
          ChangeNotifierProvider<WalletController>.value(
              value: WalletController(walletServiceInterface: purse)),
          ChangeNotifierProvider<AuthController>.value(
              value: AuthController(authServiceInterface: _Door())),
        ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final String language in ['ar', 'en']) {
    testWidgets('the field says what is missing on a small phone, in $language',
        (tester) async {
      const EmailAsked everyWay = EmailAsked(forEveryWay: true);
      await open(
          tester, const EmailOfTheCustomer(everyWay, way: 'cash_on_delivery'),
          language: language);

      expect(find.textContaining(words(language, 'your_email_address')),
          findsOneWidget);
      expect(checkout.hasTheEmailFor(everyWay, 'cash_on_delivery'), isFalse);
      await tester.pump();
      expect(find.text(words(language, 'email_is_required')), findsOneWidget);
      expect(EmailWithThePayment.fields, isEmpty);

      await tester.enterText(find.byType(TextField), ' mona+1@example.com ');
      await tester.pump();
      expect(find.text(words(language, 'email_is_required')), findsNothing);
      expect(checkout.hasTheEmailFor(everyWay, 'cash_on_delivery'), isTrue);
      expect(
          EmailWithThePayment.fields, {'customer_email': 'mona+1@example.com'});
      expect(EmailWithThePayment.inTheAddress,
          '&customer_email=mona%2B1%40example.com');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an address on record is read and not asked for', (tester) async {
    const EmailAsked known =
        EmailAsked(forEveryWay: true, known: 'mona@example.com');
    await open(tester, const EmailOfTheCustomer(known, way: 'zigzag_pay'));

    expect(find.byType(CustomTextFieldWidget), findsNothing);
    expect(find.textContaining('mona@example.com'), findsOneWidget);
    expect(checkout.hasTheEmailFor(known, 'zigzag_pay'), isTrue);
    expect(EmailWithThePayment.fields, isEmpty);
  });

  testWidgets('a way that does not need it asks nothing and sends nothing',
      (tester) async {
    const EmailAsked some =
        EmailAsked(forEveryWay: false, gateways: {'zigzag_pay'});
    await open(tester, const EmailOfTheCustomer(some, way: 'other_pay'));

    expect(find.byType(CustomTextFieldWidget), findsNothing);
    checkout.emailController.text = 'mona@example.com';
    expect(checkout.hasTheEmailFor(some, 'other_pay'), isTrue);
    expect(EmailWithThePayment.fields, isEmpty);
  });

  testWidgets(
      'money for the wallet goes by the ways and the address the shop asks for',
      (tester) async {
    await open(tester, const AddFundDialogueWidget(),
        size: const Size(400, 1400),
        told: <String, dynamic>{
          'methods': [way('zigzag_pay')],
          'in_order': ['zigzag_pay'],
          'customer_email': asked(gateways: ['zigzag_pay']),
        });

    expect(till.askedForTheWallet, [true]);
    expect(find.text('The old_pay'), findsNothing);
    expect(checkout.selectedDigitalPaymentMethodName, 'zigzag_pay');

    await tester.enterText(find.byType(TextField).first, '50');
    Future<void> add() async {
      await tester.tap(find.byType(CustomButton).last);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await add();
    expect(purse.started, isEmpty);
    expect(find.text(words('en', 'email_is_required')), findsWidgets);

    await tester.enterText(find.byType(TextField).last, 'mona@example.com');
    await add();
    expect(purse.started.single.$1, 'zigzag_pay');
    expect(purse.started.single.$2, {'customer_email': 'mona@example.com'});
    await tester.pump(const Duration(seconds: 5));
  });

  for (final String language in ['ar', 'en']) {
    testWidgets('two wallets are one entry that opens, in $language',
        (tester) async {
      String? chosen;
      await open(
          tester,
          SingleChildScrollView(
            child: PaymentChoices(online: [
              for (final (place, told) in [
                way('zigzag_pay', kinds: ['pay_code']),
                way('wallet_a', kinds: ['mobile_wallet']),
                way('wallet_b', kinds: ['mobile_wallet']),
              ].indexed)
                (place, PaymentMethods.fromJson(told)),
            ], inOrder: const [
              'wallet_b',
              'zigzag_pay',
              'wallet_a'
            ], onOnline: (_, key) => chosen = key),
          ),
          language: language);

      final Finder group = find.text(words(language, 'all_wallets'));
      expect(group, findsOneWidget);
      expect(find.text('What zigzag_pay means'), findsOneWidget);
      expect(tester.getTopLeft(group).dy,
          lessThan(tester.getTopLeft(find.text('The zigzag_pay')).dy));
      expect(find.text('The wallet_a'), findsNothing);

      await tester.tap(group);
      await tester.pump();
      expect(chosen, isNull);
      await tester.tap(find.text('The wallet_a'));
      expect(chosen, 'wallet_a');
      expect(find.text('The wallet_b'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one wallet stands by its own name', (tester) async {
    await open(
        tester,
        PaymentChoices(online: [
          (
            0,
            PaymentMethods.fromJson(way('wallet_a', kinds: ['mobile_wallet']))
          ),
        ]));

    expect(find.text('The wallet_a'), findsOneWidget);
    expect(find.text(words('en', 'all_wallets')), findsNothing);
  });

  for (final String? page in [null, 'https://shop.example/pay/attempt/p-1']) {
    testWidgets(
        'an open payment ${page == null ? 'with nothing to open only waits' : 'leads back to its code'}',
        (tester) async {
      await open(
          tester,
          OpenPaymentNotice(
              OpenPayment.fromJson(<String, dynamic>{
                'payment_id': 'p-1',
                'amount': '20.00',
                'currency': 'SAR',
                'page': page,
              })!,
              isOfThis: true,
              onDecided: (_) async {}));

      expect(find.text(words('en', 'go_on_with_it')),
          page == null ? findsNothing : findsOneWidget);
      expect(find.text(words('en', 'do_not_pay_for_it_again')),
          page == null ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
