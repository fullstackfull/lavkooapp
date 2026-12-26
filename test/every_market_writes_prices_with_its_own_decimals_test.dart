import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_amount_calculation.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/currency_decimals.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// B-03 and J-109: with the config loaded, every market writes a price with the decimals of the currency it PRINTS and with the mark of that
/// currency, through the formatter the screens use.
///
/// What each market answers is read from the files of `test/fixtures`, which are the bytes the server's own test holds its route to
/// (`EveryMarketsMoneyAnswerIsTheContractTheAppReadsTest`, `tests/Fixtures/contracts/storefront-money-<market>.json`). The default market keeps
/// the platform's money, converted at the rate of the currency the customer chose, so its decimals are asked after the rate; a shop that names
/// none is read with the decimals of the standard, never in whole numbers (F-045).
///
///   flutter test test/every_market_writes_prices_with_its_own_decimals_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/every_market_writes_prices_with_its_own_decimals_test.dart
const Map<String, String> _marks = <String, String>{
  'SAR': 'SR',
  'AED': 'AED',
  'KWD': 'KD',
  'QAR': 'QR',
  'BHD': 'BD',
  'OMR': 'RO',
};

const Map<String, double> _rates = <String, double>{
  'SAR': 3.75,
  'AED': 3.67,
  'KWD': 0.307,
  'QAR': 3.64,
  'BHD': 0.376,
  'OMR': 0.385,
};

Map<String, dynamic> _answerOf(String market) => <String, dynamic>{
      ...json.decode(File(
              'test/fixtures/storefront_money_${market.toLowerCase()}_config.json')
          .readAsStringSync()) as Map<String, dynamic>,
      'currency_list': <Map<String, dynamic>>[
        for (final MapEntry<String, String> mark in _marks.entries)
          <String, dynamic>{
            'id': 1,
            'name': mark.key,
            'code': mark.key,
            'symbol': mark.value,
            'exchange_rate': _rates[mark.key],
          },
      ],
    };

/// The Saudi answer of a server that names no decimals, and whose operator typed [typed] in the setting the older app versions read.
Map<String, dynamic> _saudiAnswerNamingNoDecimals({int typed = 0}) =>
    _answerOf('SA')
      ..remove('currency_decimals')
      ..['decimal_point_settings'] = typed;

class _Splash extends SplashController {
  _Splash(this._config, this._chosen) : super(splashServiceInterface: null);

  final ConfigModel _config;
  final String _chosen;

  @override
  ConfigModel? get configModel => _config;

  @override
  CurrencyList? get myCurrency => _config.currencyList!
      .singleWhere((CurrencyList currency) => currency.code == _chosen);

  @override
  CurrencyList? get usdCurrency => usDollar;
}

class _NoOrderServer implements OrderDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The app with its config loaded, on [market], for a customer who chose [currency] in the settings, over [child].
Future<BuildContext> _open(WidgetTester tester,
    {required Map<String, dynamic> answer,
    String market = 'SA',
    String currency = 'SAR',
    Widget child = const SizedBox()}) async {
  SharedPreferences.setMockInitialValues(
      <String, Object>{AppConstants.storefrontCountry: market});
  final SharedPreferences preferences = await SharedPreferences.getInstance();

  late BuildContext context;
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<StorefrontController>.value(
          value: StorefrontController(
              storefrontServiceInterface: NoStorefrontServer(),
              storefrontChoice: StorefrontChoice(preferences, enabled: true))),
      ChangeNotifierProvider<SplashController>.value(
          value: _Splash(ConfigModel.fromJson(answer), currency)),
    ],
    child: MaterialApp(
      supportedLocales: const <Locale>[Locale('en')],
      localizationsDelegates: appLocalizations,
      home: Scaffold(body:
          SingleChildScrollView(child: Builder(builder: (BuildContext built) {
        context = built;

        return child;
      }))),
    ),
  ));
  await tester.pump();

  return context;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the default market', () {
    // 12.499 riyals after the rate, so an amount rounded before it would be another price.
    const double amount = 3.333;

    testWidgets('writes a riyal with its two decimals once the shop names them',
        (WidgetTester tester) async {
      final BuildContext context = await _open(tester, answer: _answerOf('SA'));

      expect(PriceConverter.convertPrice(context, amount), '12.50 SR');
      expect(PriceConverter.convertPrice(context, 400), '1,500.00 SR');
      expect(
          PriceConverter.convertPriceWithoutSymbol(context, amount), '12.50');
      expect(PriceConverter.getUnitCurrency(context, 1234.5), '1,234.50 SR');
    });

    testWidgets(
        'writes 13.99 as 13.99 whatever the shop names and whatever its operator typed',
        (WidgetTester tester) async {
      for (final Map<String, dynamic> answer in <Map<String, dynamic>>[
        _answerOf('SA'),
        for (final int typed in <int>[0, 1, 2, 3])
          _saudiAnswerNamingNoDecimals(typed: typed),
      ]) {
        final BuildContext context = await _open(tester, answer: answer);
        const double inTheBase = 13.99 / 3.75;

        expect(PriceConverter.convertPrice(context, inTheBase), '13.99 SR');
        expect(PriceConverter.convertPriceWithoutSymbol(context, inTheBase),
            '13.99');
        expect(PriceConverter.getUnitCurrency(context, 13.99), '13.99 SR');
        expect(PriceConverter.convertPrice(context, 400), '1,500.00 SR');
        expect(PriceConverter.decimalsToType(context), 2);
      }
    });

    testWidgets('writes a dinar to the fils where the shop names no decimals',
        (WidgetTester tester) async {
      final BuildContext context = await _open(tester,
          answer: _saudiAnswerNamingNoDecimals(), currency: 'KWD');

      expect(PriceConverter.convertPrice(context, 10), '3.070 KD');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 10), '3.070');
      expect(PriceConverter.getUnitCurrency(context, 1.255), '1.255 KD');
      expect(PriceConverter.decimalsToType(context), 3);
    });

    testWidgets(
        'writes the currency the customer chose with the decimals of that one',
        (WidgetTester tester) async {
      const Map<String, String> tenDollars = <String, String>{
        'AED': '36.70 AED',
        'KWD': '3.070 KD',
        'QAR': '36.40 QR',
        'BHD': '3.760 BD',
        'OMR': '3.850 RO',
      };
      for (final MapEntry<String, String> price in tenDollars.entries) {
        final BuildContext context =
            await _open(tester, answer: _answerOf('SA'), currency: price.key);

        expect(PriceConverter.convertPrice(context, 10), price.value);
        expect(PriceConverter.convertPriceWithoutSymbol(context, 10),
            price.value.replaceAll(RegExp(' [A-Z]+'), ''));
        expect(PriceConverter.getUnitCurrency(context, 1.5),
            endsWith(_marks[price.key]!));
      }
      final BuildContext inDinars =
          await _open(tester, answer: _answerOf('SA'), currency: 'KWD');
      expect(PriceConverter.getUnitCurrency(inDinars, 1.5), '1.500 KD');
    });

    testWidgets(
        'writes a currency the shop names no decimals for by the standard',
        (WidgetTester tester) async {
      final Map<String, dynamic> answer = _answerOf('SA')
        ..['currency_decimals'] = <String, dynamic>{'KWD': 3, 'SAR': 'many'};
      final BuildContext context = await _open(tester, answer: answer);

      expect(PriceConverter.convertPrice(context, amount), '12.50 SR');
    });

    testWidgets('writes a share as a share, whatever the decimals of the money',
        (WidgetTester tester) async {
      final BuildContext context =
          await _open(tester, answer: _saudiAnswerNamingNoDecimals());

      expect(PriceConverter.percentageCalculation(context, 10, 12.5, 'percent'),
          '-12.5%');
      expect(PriceConverter.percentageCalculation(context, 10, 15, 'percent'),
          '-15%');
      expect(PriceConverter.percentageCalculation(context, 10, 20, 'percent'),
          '-20%');
    });
  });

  group('a market that trades in its own currency', () {
    const Map<String, String> twelveAndAHalf = <String, String>{
      'AE': '12.50 AED',
      'QA': '12.50 QR',
      'KW': '12.500 KD',
      'BH': '12.500 BD',
      'OM': '12.500 RO',
    };

    for (final MapEntry<String, String> price in twelveAndAHalf.entries) {
      testWidgets('writes 12.5 in ${price.key} as ${price.value}',
          (WidgetTester tester) async {
        final BuildContext context = await _open(tester,
            answer: _answerOf(price.key), market: price.key);

        expect(PriceConverter.convertPrice(context, 12.5), price.value);
        expect(PriceConverter.getUnitCurrency(context, 12.5), price.value);
        expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5),
            price.value.split(' ').first);
      }, skip: !StorefrontConfig.enabled);
    }
  });

  group('the change of an order of the point of sale', () {
    // 10.125 of products paid with 12.500: a total cut to two decimals first would leave 2.370 or 2.380 and not 2.375.
    Future<void> openTheBill(WidgetTester tester,
        {required Map<String, dynamic> answer,
        required Map<String, dynamic> soldIn,
        String market = 'SA',
        String currency = 'SAR'}) async {
      final OrderDetailsController details = OrderDetailsController(
          orderDetailsServiceInterface: _BillOf(<String, dynamic>{
        'id': 1,
        'order_type': 'POS',
        'order_status': 'delivered',
        'payment_status': 'paid',
        'order_amount': 10.125,
        'discount_amount': 0,
        'shipping_cost': 0,
        'extra_discount': 0,
        'paid_amount': 12.5,
        ...soldIn,
      }));
      await details.getOrderDetails('1');
      await details.getOrderFromOrderId('1');
      await _open(tester,
          answer: answer,
          market: market,
          currency: currency,
          child: OrderAmountCalculation(
              itemTotalAmount: 10.125,
              discount: 0,
              eeDiscount: 0,
              tax: 0,
              shippingCost: 0,
              referAndEarnDiscount: 0,
              orderProvider: details));
    }

    testWidgets('keeps the third decimal of a dinar',
        (WidgetTester tester) async {
      await openTheBill(tester,
          answer: _answerOf('KW'),
          market: 'KW',
          soldIn: <String, dynamic>{
            'storefront_country': 'KW',
            'currency_code': 'KWD',
            'currency_rate': '1.00000000',
          });

      expect(find.text('2.375 KD'), findsOneWidget);
    }, skip: !StorefrontConfig.enabled);

    testWidgets('is not rounded before the rate where the shop names decimals',
        (WidgetTester tester) async {
      await openTheBill(tester,
          answer: _answerOf('SA'), soldIn: const <String, dynamic>{});

      expect(find.text('8.91 SR'), findsOneWidget);
    });

    testWidgets('is the same where the shop names no decimals',
        (WidgetTester tester) async {
      await openTheBill(tester,
          answer: _saudiAnswerNamingNoDecimals(),
          soldIn: const <String, dynamic>{});

      expect(find.text('8.91 SR'), findsOneWidget);
    });
  });

  test('a shop that sends no decimals, or none a currency has, names none', () {
    for (final Object? sent in <Object?>[
      null,
      'three',
      3,
      <int>[3]
    ]) {
      expect(CurrencyDecimals.fromJson(sent).of('KWD'), isNull);
    }
    final CurrencyDecimals named = CurrencyDecimals.fromJson(
        <String, dynamic>{'kwd': '3', 'SAR': 2, 'XXX': 9, 'YYY': -1});

    expect(<int?>[
      for (final String code in <String>['KWD', 'sar', 'XXX', 'YYY'])
        named.of(code)
    ], <int?>[
      3,
      2,
      null,
      null
    ]);
    expect(named.of(null), isNull);
  });
}

class _BillOf extends _NoOrderServer {
  _BillOf(this.order);

  final Map<String, dynamic> order;

  @override
  Future<dynamic> getOrderFromOrderId(String orderID) async => answered(order);

  @override
  Future<dynamic> getOrderDetails(String orderID) async =>
      answered(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 9001,
          'order_id': 1,
          'qty': 1,
          'price': 10.125,
          'tax': 0,
          'discount': 0,
          'order': <String, dynamic>{
            'is_shipping_free': false,
            'order_status': 'delivered',
          },
          'product_details': <String, dynamic>{
            'id': 31,
            'name': 'Vitamin C',
            'slug': 'vitamin-c',
            'product_type': 'physical',
          },
        },
      ]);
}
