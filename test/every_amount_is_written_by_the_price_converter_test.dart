import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/features/more/widgets/account_purse.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';

import 'app_screen_harness.dart';

/// Every amount of the app is written with the decimals of its own currency, by one writer (F-045, the owner's decision of 2026-12-26).
///
///   flutter test test/every_amount_is_written_by_the_price_converter_test.dart
///   flutter test --dart-define=GCC_STOREFRONTS_ENABLED=true test/every_amount_is_written_by_the_price_converter_test.dart
///
/// `money_formatter_inventory_test.dart` counts the uses of `toStringAsFixed` and `NumberFormat`. What it does not see is an amount a screen
/// puts into a text as it is, `'${order.orderAmount}'`, which prints 13.9 for 13.90 and 12.5 for a dinar's 12.500; the census below does.
const Map<String, Map<String, String>> _looked = <String, Map<String, String>>{
  'lib/features/product/screens/brand_and_category_product_screen.dart':
      <String, String>{
    "_priceMin ?? '0'": 'the filter as the customer typed it',
    "_priceMax ?? '∞'": 'the filter as the customer typed it',
  },
  'lib/features/wallet/widgets/wallet_ledger.dart': <String, String>{
    'entry.amount': 'written by PriceConverter where the entry is made',
  },
  'lib/features/loyaltyPoint/widget/points_diary.dart': <String, String>{
    'entry.amount': 'a count of points',
  },
  'lib/features/order_details/widgets/order_payment_info_widget.dart':
      <String, String>{
    'amount': 'written by PriceConverter where the change is asked for',
  },
  'lib/features/dynamic_theme/renderers/content_section_renderer.dart':
      <String, String>{
    'price.round()': 'a bound of a price in the address of a page',
    'price': 'a bound of a price in the address of a page',
  },
  'lib/features/dynamic_theme/renderers/utility_section_renderer.dart':
      <String, String>{
    'discount.truncate()': 'a discount in per cent',
  },
};

/// The names an amount goes by. A count of products, a total of pages and a rating go by others.
final RegExp _namesAnAmount = RegExp(
    r'(price|amount|balance|cost|discount|fee|charge|payable|refundable|earning|subtotal|sub_total)(ed)?(min|max)?$',
    caseSensitive: false);

final RegExp _putIntoAText =
    RegExp(r'\$(?:\{((?:[^{}]|\{[^{}]*\})*)\}|([A-Za-z_]\w*))');

final RegExp _madeAText = RegExp(
    r'''([\w.!?]*(?:price|amount|balance|cost|discount|payable)\w*[!?]*)\.toString\(\)''',
    caseSensitive: false);

const List<String> _writers = <String>[
  'PriceConverter.',
  'StorefrontMoney.',
  'getTranslated(',
  'money(',
];

/// The amounts [source] puts into a text without the writer of money.
Set<String> amountsWrittenAsTheyAre(String source) {
  final Set<String> found = <String>{};

  for (final String line in source.split('\n')) {
    if (line.trimLeft().startsWith('//') || line.contains(RegExp(r'\blog\('))) {
      continue;
    }
    final Iterable<String> texts = <String>[
      for (final RegExpMatch match in _putIntoAText.allMatches(line))
        match.group(1) ?? match.group(2)!,
      if (line.contains('Text('))
        for (final RegExpMatch match in _madeAText.allMatches(line))
          match.group(1)!,
    ];
    for (final String expression in texts) {
      final String name = expression
          .split('??')
          .first
          .trim()
          .replaceAll(RegExp(r'\.(round|truncate|toInt|toString)\(\)$'), '')
          .replaceAll(RegExp(r'[!?]+$'), '');
      if (_namesAnAmount.hasMatch(name) && !_writers.any(expression.contains)) {
        found.add(expression.trim());
      }
    }
  }

  return found;
}

/// The screens and what they are made of: what a repository puts into an address is not read by anybody.
bool _isOnAScreen(String path) =>
    path.endsWith('.dart') &&
    (path.contains('/screens/') ||
        path.contains('/widgets/') ||
        path.contains('/widget/') ||
        path.contains('/renderers/') ||
        path.startsWith('lib/common/'));

class _Holder implements ProfileServiceInterface {
  _Holder(this.balance);

  final double balance;

  @override
  Future<dynamic> getProfileInfo() async =>
      answered(<String, dynamic>{'id': 1, 'wallet_balance': balance});

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}

/// The customer, with [balance] in their wallet.
Future<SingleChildWidget> _holding(double balance) async {
  final ProfileController profile =
      ProfileController(profileServiceInterface: _Holder(balance));
  addTearDown(profile.dispose);
  await profile.getUserInfo();

  return ChangeNotifierProvider<ProfileController>.value(value: profile);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the census', () {
    test('finds no amount but the ones that were looked at', () {
      final Map<String, Set<String>> found = <String, Set<String>>{
        for (final FileSystemEntity entity
            in Directory('lib').listSync(recursive: true))
          if (entity is File && _isOnAScreen(entity.path))
            if (amountsWrittenAsTheyAre(entity.readAsStringSync())
                case final Set<String> amounts when amounts.isNotEmpty)
              entity.path: amounts,
      };

      expect(
          found,
          <String, Set<String>>{
            for (final MapEntry<String, Map<String, String>> file
                in _looked.entries)
              file.key: file.value.keys.toSet(),
          },
          reason:
              'an amount of money is written by PriceConverter, with the decimals of its currency; anything else is listed above with what it is');
    });

    test('sees an amount however it is put into a text', () {
      for (final String offender in <String>[
        r"Text('${order.orderAmount}')",
        r"Text('${order.orderAmount ?? 0} SAR')",
        r"Text('$price')",
        r"Text('$symbol $discountAmount')",
        r"Text('${coupon.discount!}')",
        r"Text('${price.round()}')",
        r'Text(order.shippingCost.toString())',
        r"text: 'SR ${wallet?.balance}',",
      ]) {
        expect(amountsWrittenAsTheyAre(offender), isNotEmpty, reason: offender);
      }
    });

    test('leaves alone what the writer wrote and what is no amount', () {
      for (final String line in <String>[
        r"Text('${PriceConverter.convertPrice(context, order.orderAmount)}')",
        r"Text('${getTranslated('amount', context)}')",
        r"Text('${model.totalSize} ${getTranslated('products', context)}')",
        r"// Text('${order.orderAmount}')",
        r"Text('${product.reviewCount ?? 0}')",
      ]) {
        expect(amountsWrittenAsTheyAre(line), isEmpty, reason: line);
      }
    });
  });

  group('the decimals of a currency', () {
    test('are its own where the server names none', () {
      expect(<String, int>{
        for (final String code in <String>[
          'SAR', 'AED', 'QAR', 'EGP', 'SYP', 'KWD', 'BHD', 'OMR', 'JOD',
          'JPY', //
        ])
          code: StorefrontMoney.decimalsOf(code),
      }, <String, int>{
        'SAR': 2, 'AED': 2, 'QAR': 2, 'EGP': 2, 'SYP': 2, //
        'KWD': 3, 'BHD': 3, 'OMR': 3, 'JOD': 3, 'JPY': 0,
      });
    });

    test('are the ones the server names where it names them', () {
      expect(StorefrontMoney.decimalsOf('SYP', named: 0), 0);
      expect(StorefrontMoney.decimalsOf('KWD', named: 3), 3);
    });
  });

  group('one amount on one screen', () {
    for (final (:CurrencyList currency, :String written)
        in <({CurrencyList currency, String written})>[
      (currency: _money('SAR', 'SR'), written: 'SR 13.99'),
      (currency: _money('KWD', 'KD'), written: 'KD 13.990'),
      (currency: _money('EGP', 'EGP'), written: 'EGP 13.99'),
      (currency: _money('SYP', 'SYP'), written: 'SYP 13.99'),
    ]) {
      testWidgets('is written $written', (WidgetTester tester) async {
        await ScreenHarness.open(tester,
            screen: const Scaffold(
                body: AccountPurse(hasWallet: true, hasPoints: false)),
            providers: <SingleChildWidget>[
              _chosen(currency),
              await _holding(13.99)
            ]);

        expect(find.text(written), findsOneWidget);
      }, skip: StorefrontConfig.enabled);
    }

    testWidgets('is written with the fils of a storefront of Kuwait',
        (WidgetTester tester) async {
      await ScreenHarness.open(tester,
          screen: const Scaffold(
              body: AccountPurse(hasWallet: true, hasPoints: false)),
          providers: <SingleChildWidget>[await _holding(1.255)],
          customerOn: 'KW',
          listed: const <StorefrontCountry>[
            StorefrontCountry(
                code: 'KW', path: '/kw', currency: 'KWD', sellable: true)
          ]);

      expect(find.text('KD 1.255'), findsOneWidget);
    }, skip: !StorefrontConfig.enabled);
  });

  group('an amount the customer types', () {
    for (final (String code, String kept) in <(String, String)>[
      ('KWD', '1.255'),
      ('SAR', '1.25'),
    ]) {
      testWidgets('takes the decimals of $code', (WidgetTester tester) async {
        final TextEditingController typed = TextEditingController();
        addTearDown(typed.dispose);
        await ScreenHarness.open(tester,
            screen: Scaffold(body: ChangeAmountField(typed)),
            providers: <SingleChildWidget>[_chosen(_money(code, code))]);

        await tester.enterText(find.byType(EditableText), '1.25');
        await tester.enterText(find.byType(EditableText), '1.255');

        expect(typed.text, kept);
      }, skip: StorefrontConfig.enabled);
    }
  });
}

CurrencyList _money(String code, String symbol) =>
    CurrencyList(id: 1, code: code, symbol: symbol, exchangeRate: 1);

SingleChildWidget _chosen(CurrencyList currency) =>
    ChangeNotifierProvider<SplashController>.value(value: _Splash(currency));

/// A shop whose server names no decimals and whose operator typed none, which is the shop that used to print 14 for 13.99.
class _Splash extends SplashWithConfig {
  _Splash(this._currency) : super(shopConfig());

  final CurrencyList _currency;

  @override
  CurrencyList? get myCurrency => _currency;
}
