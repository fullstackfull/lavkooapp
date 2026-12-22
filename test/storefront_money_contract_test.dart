import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_money_block.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';

/// The money block THIS APP PARSES, read from the file the server's own test writes (B-03, GCC-05).
///
/// `storefront_money_block_test.dart` and `storefront_money_test.dart` beside this file prove what the parser and the writer do with a block.
/// Every block in them is written by hand in Dart -- what the author of those tests believed the server sends. That is the half of the
/// contract this app can see, and on its own it cannot catch the failure that matters: a server that sends a different shape, or no block at
/// all, leaves every one of those cases green while the app quietly falls back to its built-in table of three currency codes. Keeping a
/// second copy of the shop's decimals is the exact thing reading the block was meant to stop.
///
/// So the expectation here is not written in Dart. `tests/Fixtures/contracts/storefront-money-kw.json` in the backend repository is committed
/// beside a test that drives `GET /api/v1/config` on the Kuwaiti market and asserts the file equals the block that route really sent --
/// change the answer's shape there and that test goes red until the file is regenerated. This file is the same bytes, and these cases read
/// THEM. Server to file to app, each link failing in its own repository.
///
/// Updating it: regenerate on the backend, copy the file here, run this. A case here that goes red means the app no longer reads what the
/// server now sends, which is the whole point of the arrangement and is never fixed by editing the fixture.
void main() {
  /// Kuwait, because its currency is one of the three written with three decimals and so the one where a wrong answer shows.
  const String fixture = 'test/fixtures/storefront_money_kw_config.json';

  const String currency = 'KWD';
  const String symbol = 'KD';
  const int decimals = 3;

  /// Exactly the fields the parser reads. The backend's test asserts the same set against its answer, so the two repositories state one list.
  const List<String> keysTheParserReads = <String>[
    'currency',
    'decimals',
    'symbol',
    'symbol_position',
  ];

  Map<String, dynamic> theAnswerTheServerSends() {
    final File file = File(fixture);

    expect(file.existsSync(), isTrue,
        reason:
            '$fixture is missing. It is a copy of tests/Fixtures/contracts/storefront-money-kw.json in the backend repository.');

    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }

  group('the block the server really sends', () {
    test('names the fields this app reads, and no others', () {
      final List<String> keys = (theAnswerTheServerSends()['storefront_money']
              as Map<String, dynamic>)
          .keys
          .toList()
        ..sort();

      expect(keys, keysTheParserReads,
          reason:
              'the server has changed the block. A field gone is null to this app from now on, and a field added is one it never reads.');
    });

    test('is read by the config model the app starts from', () {
      final ConfigModel config =
          ConfigModel.fromJson(theAnswerTheServerSends());

      expect(config.storefrontMoney, isNotNull,
          reason:
              'the answer carries a block and the model found none, so every price in this market would be written by the built-in table');
      expect(config.storefrontMoney!.currency, currency);
      expect(config.storefrontMoney!.symbol, symbol);
      expect(config.storefrontMoney!.decimals, decimals);
      expect(config.storefrontMoney!.symbolOnRight, isTrue);
      expect(config.storefrontMoney!.isMoneyOf(currency), isTrue);
    });

    test('writes a Kuwaiti price with the three decimals it named', () {
      final StorefrontMoneyBlock block =
          ConfigModel.fromJson(theAnswerTheServerSends()).storefrontMoney!;

      expect(
        StorefrontMoney.format(12.3456,
            currencyCode: block.currency,
            symbol: block.symbol,
            symbolOnRight: block.symbolOnRight ?? false,
            decimals: block.decimals),
        '12.346 KD',
      );
      expect(
        StorefrontMoney.formatWithoutSymbol(1234.5,
            currencyCode: block.currency, decimals: block.decimals),
        '1,234.500',
      );
    });

    /// The number the app writes with has to be the server's. Both agree on three for KWD, so agreement alone proves nothing: this asks what
    /// the app would do with the server's number if the shop ever named another, which is the case the block exists for.
    test('and the number the app writes with is the server\'s, not its own',
        () {
      final StorefrontMoneyBlock block =
          ConfigModel.fromJson(theAnswerTheServerSends()).storefrontMoney!;

      expect(StorefrontMoney.decimalsOf(block.currency, named: block.decimals),
          decimals);
      expect(StorefrontMoney.decimalsOf(block.currency, named: 2), 2,
          reason: 'a shop that says two places is written with two');
      expect(StorefrontMoney.decimalsOf(block.currency), decimals,
          reason:
              'and the built-in table still answers when the shop names none');
    });

    /// The side of the mark is a field of the ANSWER and not of the block, and the app falls back to it when the block names no side, so the
    /// fixture carries it and this pins that the two agree. A disagreement would put the mark on the wrong side of a number a customer reads.
    test('states the same side of the mark as the answer around it', () {
      final Map<String, dynamic> answer = theAnswerTheServerSends();
      final ConfigModel config = ConfigModel.fromJson(answer);

      expect(answer['currency_symbol_position'], 'right');
      expect(config.currencySymbolPosition, 'right');
      expect(config.storefrontMoney!.symbolOnRight, isTrue);
    });
  });
}
