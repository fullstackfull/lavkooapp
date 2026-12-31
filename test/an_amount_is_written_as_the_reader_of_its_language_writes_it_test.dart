import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';
import 'package:syriapharmacy/helper/price_converter.dart';

import 'app_screen_harness.dart';

/// A French reader sees "1 234,50 €" and an Italian "1.234,50 €", with spaces a line is never broken at; to everybody else an amount stands
/// as it always did, and what is typed or sent to the shop is the same in every language.
///
///   flutter test test/an_amount_is_written_as_the_reader_of_its_language_writes_it_test.dart
const List<double> _amounts = <double>[1234.5, 0.99, 1000000, -1234.5, 0];

const Map<String, List<String>> _written = <String, List<String>>{
  'fr': <String>[
    '1\u00A0234,50\u00A0€',
    '0,99\u00A0€',
    '1\u00A0000\u00A0000,00\u00A0€',
    '-1\u00A0234,50\u00A0€',
    '0,00\u00A0€',
  ],
  'it': <String>[
    '1.234,50\u00A0€',
    '0,99\u00A0€',
    '1.000.000,00\u00A0€',
    '-1.234,50\u00A0€',
    '0,00\u00A0€',
  ],
  'en': <String>['€1,234.50', '€0.99', '€1,000,000.00', '€-1,234.50', '€0.00'],
  'ar': <String>['€1,234.50', '€0.99', '€1,000,000.00', '€-1,234.50', '€0.00'],
};

final CurrencyList _euro =
    CurrencyList(id: 1, code: 'EUR', symbol: '€', exchangeRate: 1);

class _InEuro extends SplashWithConfig {
  _InEuro({String side = 'left'})
      : super(ConfigModel(
            currencySymbolPosition: side, currencyList: <CurrencyList>[_euro]));

  @override
  CurrencyList? get myCurrency => _euro;

  @override
  CurrencyList? get usdCurrency => _euro;
}

/// What [write] says to a reader of [language].
Future<T> _said<T>(WidgetTester tester, String language,
    T Function(BuildContext context) write,
    {_InEuro? shop}) async {
  late T said;
  await ScreenHarness.open(tester,
      locale: Locale(language),
      screen: _readIn(language, Builder(builder: (BuildContext context) {
        said = write(context);
        return const SizedBox();
      })),
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<SplashController>.value(value: shop ?? _InEuro())
      ]);
  await tester.pump();

  return said;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final MapEntry<String, List<String>> language in _written.entries) {
    testWidgets('every writer of money follows ${language.key}',
        (WidgetTester tester) async {
      final List<List<String>> said =
          await _said(tester, language.key, (BuildContext context) {
        return <List<String>>[
          <String>[
            for (final double amount in _amounts)
              PriceConverter.convertPrice(context, amount)
          ],
          <String>[
            for (final double amount in _amounts)
              PriceConverter.convertOrderPrice(context, amount, market: null)
          ],
          <String>[
            for (final double amount in _amounts)
              PriceConverter.getUnitCurrency(context, amount)
          ],
        ];
      });

      expect(said, everyElement(language.value));
    }, skip: StorefrontConfig.enabled);

    testWidgets('what is typed and sent is the same in ${language.key}',
        (WidgetTester tester) async {
      final (String, String) said = await _said(
          tester,
          language.key,
          (BuildContext context) => (
                PriceConverter.amountToType(context, 1234.5),
                PriceConverter.convertPriceWithoutSymbol(context, 1234.5),
              ));

      expect(said, ('1234.50', '1,234.50'));
    }, skip: StorefrontConfig.enabled);
  }

  testWidgets('the side the shop chose is that of the other languages',
      (WidgetTester tester) async {
    String write(BuildContext context) =>
        PriceConverter.convertPrice(context, 1234.5);

    expect(await _said(tester, 'fr', write, shop: _InEuro(side: 'right')),
        '1\u00A0234,50\u00A0€');
    expect(await _said(tester, 'en', write, shop: _InEuro(side: 'right')),
        '1,234.50€');
  }, skip: StorefrontConfig.enabled);

  testWidgets('a share has the marks of the language as well',
      (WidgetTester tester) async {
    expect(
        await _said(
            tester,
            'fr',
            (BuildContext context) => PriceConverter.percentageCalculation(
                context, 100, 12.5, 'percent')),
        '-12,5\u00A0%');
  });

  testWidgets('an amount is written before a page is built',
      (WidgetTester tester) async {
    await ScreenHarness.open(tester,
        screen: _readIn('fr', const _WritesAtOnce()),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<SplashController>.value(value: _InEuro())
        ]);

    expect(find.text('0,99\u00A0€'), findsOneWidget);
  }, skip: StorefrontConfig.enabled);

  group('an amount that is drawn', () {
    test('has its sign and its decimals apart from its whole', () {
      expect(LavkooMoney.partsOf('1\u00A0234,50\u00A0€', language: 'fr'), <(
        String,
        bool
      )>[('1\u00A0234', true), (',50', false), ('\u00A0€', false)]);
      expect(LavkooMoney.partsOf('-1.234,50\u00A0€', language: 'it'), <(
        String,
        bool
      )>[('-1.234', true), (',50', false), ('\u00A0€', false)]);
      expect(LavkooMoney.partsOf('12.5%', language: 'fr'),
          <(String, bool)>[('12', true), ('.5', false), ('%', false)]);
      expect(LavkooMoney.partsOf('1,234', language: 'it'),
          <(String, bool)>[('1,234', true)]);
    });

    test('is a part of a hundred in the marks of the language', () {
      expect(AmountInWords.percent('12.5', language: 'fr'), '12,5\u00A0%');
      expect(AmountInWords.percent('12.5', language: 'it'), '12,5%');
      expect(AmountInWords.percent('12.5', language: 'en'), '12.5%');
      expect(AmountInWords.percent('12.5', language: 'ar'), '12.5%');
      expect(LavkooMoney.partsOf('12,5\u00A0%', language: 'fr'),
          <(String, bool)>[('12', true), (',5', false), ('\u00A0%', false)]);
    });

    test('is told from other words', () {
      for (final List<String> written in _written.values) {
        for (final String amount in written) {
          expect(LavkooMoney.isAmount(amount), isTrue, reason: amount);
        }
      }
      expect(LavkooMoney.isAmount('27.12.2026'), isFalse);
    });
  });
}

/// [child] for a reader of [language], one the app itself need not have the words of.
Widget _readIn(String language, Widget child) => Localizations(
      locale: Locale(language),
      delegates: const <LocalizationsDelegate<dynamic>>[
        DefaultWidgetsLocalizations.delegate,
        DefaultMaterialLocalizations.delegate,
      ],
      child: child,
    );

class _WritesAtOnce extends StatefulWidget {
  const _WritesAtOnce();

  @override
  State<_WritesAtOnce> createState() => _WritesAtOnceState();
}

class _WritesAtOnceState extends State<_WritesAtOnce> {
  late final String _price;

  @override
  void initState() {
    super.initState();
    _price = PriceConverter.convertPrice(context, .99);
  }

  @override
  Widget build(BuildContext context) => Text(_price);
}
