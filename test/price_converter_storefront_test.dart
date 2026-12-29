import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/order_market.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_money_block.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// GCC-05, J-05: the price helpers write a non-default storefront's prices in its own currency, and write everything else exactly as the
/// app always has. Storefronts are a build flag (`--dart-define=GCC_STOREFRONTS_ENABLED=true`), so the tests of a storefront with its own
/// currency only run in a build that has it on; the pins of the old output run in the default build.
///
///   flutter test test/price_converter_storefront_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/price_converter_storefront_test.dart
class _NoServer implements StorefrontServiceInterface {
  @override
  Future<bool> refreshStorefronts() async => false;
}

class _SplashWithConfig extends SplashController {
  _SplashWithConfig(this._config, this._chosenCurrency)
      : super(splashServiceInterface: null);

  final ConfigModel? _config;
  final CurrencyList? _chosenCurrency;

  @override
  ConfigModel? get configModel => _config;

  @override
  CurrencyList? get myCurrency => _chosenCurrency;

  @override
  CurrencyList? get usdCurrency =>
      _chosenCurrency?.exchangeRate == 1 ? _chosenCurrency : super.usdCurrency;
}

/// The currency the customer chose in the settings (the platform's own choice, which a storefront with its own currency does not use).
final CurrencyList _saudiRiyal =
    CurrencyList(id: 1, code: 'SAR', symbol: 'SR', exchangeRate: 3.75);

ConfigModel _configWith(
        {String position = 'left', Map<String, Object?>? storefrontMoney}) =>
    ConfigModel(
      currencySymbolPosition: position,
      currencyList: [
        CurrencyList(id: 1, code: 'SAR', symbol: 'SR', exchangeRate: 3.75),
        CurrencyList(id: 2, code: 'KWD', symbol: 'KD', exchangeRate: 0.307),
        CurrencyList(id: 3, code: 'AED', symbol: 'AED', exchangeRate: 3.67),
        CurrencyList(id: 4, code: 'OMR', symbol: 'OMR', exchangeRate: 0.385),
      ],
      storefrontMoney: StorefrontMoneyBlock.fromJson(storefrontMoney),
    );

Future<BuildContext> _contextOn({
  required String storefrontCode,
  ConfigModel? config,
  CurrencyList? chosenCurrency,
}) async {
  SharedPreferences.setMockInitialValues(
      {AppConstants.storefrontCountry: storefrontCode});
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final StorefrontController storefronts = StorefrontController(
    storefrontServiceInterface: _NoServer(),
    storefrontChoice: StorefrontChoice(preferences, enabled: true),
  );

  late BuildContext captured;
  await _pump(storefronts, config, chosenCurrency,
      (BuildContext context) => captured = context);

  return captured;
}

late WidgetTester _tester;

Future<void> _pump(StorefrontController storefronts, ConfigModel? config,
    CurrencyList? chosenCurrency, void Function(BuildContext) capture) async {
  await _tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<StorefrontController>.value(value: storefronts),
        ChangeNotifierProvider<SplashController>.value(
            value: _SplashWithConfig(config, chosenCurrency)),
      ],
      child: Builder(builder: (BuildContext context) {
        capture(context);
        return const SizedBox();
      }),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('with storefronts off (the default build), whatever the stored choice',
      () {
    testWidgets(
        'a price is written with two decimals before its currency is known',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'KW', config: null);

      expect(PriceConverter.convertPrice(context, 12.5), '12.50');
      expect(PriceConverter.convertPrice(context, null), '0.00');
      expect(
          PriceConverter.convertPrice(context, 100,
              discount: 10, discountType: 'amount'),
          '90.00');
      expect(
          PriceConverter.convertPrice(context, 200,
              discount: 10, discountType: 'percent'),
          '180.00');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.50');
      expect(PriceConverter.getUnitCurrency(context, 12.5), '12.50');
    }, skip: StorefrontConfig.enabled);

    testWidgets(
        'the currency to send and to show is the one the customer chose in the settings',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);

      expect(PriceConverter.ownCurrencyCode(context), isNull);
      expect(PriceConverter.ownCurrencySymbol(context), isNull);
      expect(PriceConverter.currencyCodeToSend(context), 'SAR');
      expect(PriceConverter.currencySymbolToShow(context), 'SR');
    }, skip: StorefrontConfig.enabled);

    testWidgets('and nothing is sent or shown before the config has arrived',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'KW', config: null);

      expect(PriceConverter.currencyCodeToSend(context), isNull);
      expect(PriceConverter.currencySymbolToShow(context), isNull);
    }, skip: StorefrontConfig.enabled);

    testWidgets(
        'a price with its discount taken off is the one the basket charges, half a coin counted as the server counts it',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'SA',
          config: _configWith(),
          chosenCurrency:
              CurrencyList(id: 1, code: 'SAR', symbol: 'SR', exchangeRate: 1));

      expect(
          PriceConverter.convertPrice(context, 75.75,
              discount: 30, discountType: 'percent'),
          'SR 53.02');
      expect(
          PriceConverter.convertWithDiscount(context, 75.75, 30, 'percent',
              quantity: 2),
          closeTo(106.05, .000001));
    }, skip: StorefrontConfig.enabled);
  });

  group(
      'with storefronts on (a build made with --dart-define=GCC_STOREFRONTS_ENABLED=true)',
      () {
    testWidgets(
        'a Kuwaiti price has three decimals, its own symbol and no conversion',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'KW', config: _configWith());

      expect(PriceConverter.convertPrice(context, 12.5), 'KD 12.500');
      expect(PriceConverter.convertPrice(context, 1234.5), 'KD 1,234.500');
      expect(
          PriceConverter.convertPrice(context, 12.5,
              discount: 10, discountType: 'amount'),
          'KD 2.500');
      expect(
          PriceConverter.convertPrice(context, 200,
              discount: 10, discountType: 'percent'),
          'KD 180.000');
      expect(
          PriceConverter.convertPrice(context, 4.915,
              discount: 10, discountType: 'percent'),
          'KD 4.423');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.500');
      expect(PriceConverter.getUnitCurrency(context, 12.5), 'KD 12.500');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'an Emirati price has two decimals, and the mark can be on the right',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'AE', config: _configWith(position: 'right'));

      expect(PriceConverter.convertPrice(context, 12.5), '12.50 AED');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.50');
    }, skip: !StorefrontConfig.enabled);

    testWidgets('the code stands in for a symbol the server did not send',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'BH', config: _configWith());

      expect(PriceConverter.convertPrice(context, 12.5), 'BHD 12.500');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'a config that has not arrived yet still gives the currency code',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'OM', config: null);

      expect(PriceConverter.convertPrice(context, 12.5), 'OMR 12.500');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'the default storefront keeps the way the app writes its prices',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context =
          await _contextOn(storefrontCode: 'SA', config: null);

      expect(PriceConverter.convertPrice(context, 12.5), '12.50');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.50');
      expect(PriceConverter.getUnitCurrency(context, 12.5), '12.50');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'a Kuwaiti storefront sends and shows its own currency, not the one chosen in the settings',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);

      expect(PriceConverter.ownCurrencyCode(context), 'KWD');
      expect(PriceConverter.ownCurrencySymbol(context), 'KD');
      expect(PriceConverter.currencyCodeToSend(context), 'KWD');
      expect(PriceConverter.currencySymbolToShow(context), 'KD');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'the code stands in for a symbol the server did not send, and before the config arrived',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext bahrain = await _contextOn(
          storefrontCode: 'BH',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);
      expect(PriceConverter.currencySymbolToShow(bahrain), 'BHD');

      final BuildContext oman = await _contextOn(
          storefrontCode: 'OM', config: null, chosenCurrency: _saudiRiyal);
      expect(PriceConverter.currencyCodeToSend(oman), 'OMR');
      expect(PriceConverter.currencySymbolToShow(oman), 'OMR');
    }, skip: !StorefrontConfig.enabled);

    testWidgets('the default storefront keeps the currency the customer chose',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'SA',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);

      expect(PriceConverter.ownCurrencyCode(context), isNull);
      expect(PriceConverter.currencyCodeToSend(context), 'SAR');
      expect(PriceConverter.currencySymbolToShow(context), 'SR');
    }, skip: !StorefrontConfig.enabled);
  });

  /// B-03, J-05: the shop sends the money of the market it answered for (`storefront_money` of `StorefrontCurrency::apiMoney`), and the app
  /// writes with THAT rather than with its own copy of the decimals. The cases above all run with no block and are the proof that a shop
  /// which sends none is written exactly as before; the cases below are what a block changes.
  /// E-49, J-427: 100 points at 50 for a dinar are two dinars, which is what the wallet is given and what the website says.
  group('what points are worth', () {
    testWidgets('one unit of the storefront\'s own money for the rate',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(position: 'right'),
          chosenCurrency: _saudiRiyal);

      final double worth =
          PriceConverter.worthOfPoints(context, 100, pointsPerUnit: 50);

      expect(worth, 2);
      expect(PriceConverter.getUnitCurrency(context, worth), '2.000 KD');
    }, skip: !StorefrontConfig.enabled);

    testWidgets('through the rate of the currency chosen, as always, elsewhere',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'SA',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);

      expect(
          PriceConverter.worthOfPoints(context, 100, pointsPerUnit: 100), 3.75);
    });

    testWidgets('nothing while the shop has not said',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'SA',
          config: _configWith(),
          chosenCurrency: _saudiRiyal);

      expect(<double>[
        PriceConverter.worthOfPoints(context, 100, pointsPerUnit: null),
        PriceConverter.worthOfPoints(context, 100, pointsPerUnit: 0),
      ], <double>[
        0,
        0
      ]);
    });
  });

  group('the money the shop names for the market', () {
    testWidgets(
        'writes the decimals the shop writes, not the ones in the app table',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(storefrontMoney: const <String, Object?>{
            'currency': 'KWD',
            'symbol': 'KD',
            'decimals': 2,
            'symbol_position': 'left',
          }));

      expect(PriceConverter.convertPrice(context, 12.5), 'KD 12.50');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.50');
      expect(PriceConverter.getUnitCurrency(context, 12.5), 'KD 12.50');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'and its mark on the side the shop names, over the currency list and the global setting',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'AE',
          config: _configWith(
              position: 'left',
              storefrontMoney: const <String, Object?>{
                'currency': 'AED',
                'symbol': 'د.إ',
                'decimals': 2,
                'symbol_position': 'right',
              }));

      expect(PriceConverter.convertPrice(context, 12.5), '12.50 د.إ');
      expect(PriceConverter.ownCurrencySymbol(context), 'د.إ');
      expect(PriceConverter.currencySymbolToShow(context), 'د.إ');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'a block for another currency is not used, because it is not this money',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(storefrontMoney: const <String, Object?>{
            'currency': 'SAR',
            'symbol': 'SR',
            'decimals': 0,
          }));

      expect(PriceConverter.convertPrice(context, 12.5), 'KD 12.500');
      expect(PriceConverter.ownCurrencySymbol(context), 'KD');
    }, skip: !StorefrontConfig.enabled);

    testWidgets(
        'and an order keeps the decimals of the currency it was sold in',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(storefrontMoney: const <String, Object?>{
            'currency': 'KWD',
            'symbol': 'KD',
            'decimals': 3,
          }));

      expect(
          PriceConverter.convertOrderPrice(context, 12.5,
              market: const OrderMarket(
                  country: 'QA', currencyCode: 'QAR', currencyRate: 1.0)),
          'QAR 12.50');
    }, skip: !StorefrontConfig.enabled);

    testWidgets('and with storefronts off it changes nothing at all',
        (WidgetTester tester) async {
      _tester = tester;
      final BuildContext context = await _contextOn(
          storefrontCode: 'KW',
          config: _configWith(storefrontMoney: const <String, Object?>{
            'currency': 'KWD',
            'symbol': 'KD',
            'decimals': 3,
          }),
          chosenCurrency: _saudiRiyal);

      expect(PriceConverter.convertPrice(context, 12.5), '12.50');
      expect(PriceConverter.convertPriceWithoutSymbol(context, 12.5), '12.50');
      expect(PriceConverter.currencySymbolToShow(context), 'SR');
    }, skip: StorefrontConfig.enabled);
  });
}
