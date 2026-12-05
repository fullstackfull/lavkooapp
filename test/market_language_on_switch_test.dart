import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/market_language_choice.dart';

/// I1-16, the app's half: switching market keeps the customer's language where the new market presents it, and falls back to that
/// market's own default otherwise. Small check of the code-completion phase; the screens and a real switch are the verification phase's.
void main() {
  const MarketLanguageChoice choice = MarketLanguageChoice();

  StorefrontCountry market({
    required String code,
    List<String> languages = const <String>[],
    String? defaultLanguage,
  }) =>
      StorefrontCountry(
        code: code,
        path: '/${code.toLowerCase()}',
        currency: code == 'SA' ? 'SAR' : 'KWD',
        languages: languages,
        defaultLanguage: defaultLanguage,
      );

  test('the language they are reading is kept where the market presents it',
      () {
    expect(
      choice.languageFor(
        market: market(
            code: 'KW', languages: <String>['ar', 'en'], defaultLanguage: 'ar'),
        reading: 'en',
      ),
      isNull,
      reason: 'keeping it means changing nothing, which is what a customer notices if it is got wrong',
    );
  });

  test("a market that does not present it gives its own default", () {
    expect(
      choice.languageFor(
        market: market(
            code: 'KW', languages: <String>['ar', 'en'], defaultLanguage: 'ar'),
        reading: 'tr',
      ),
      'ar',
    );
  });

  test('a market that presents a list but names no default gives its first', () {
    expect(
      choice.languageFor(
        market: market(code: 'KW', languages: <String>['en', 'ar']),
        reading: 'tr',
      ),
      'en',
    );
  });

  test('a market that presents no list changes nothing', () {
    expect(
      choice.languageFor(market: market(code: 'SA'), reading: 'ar'),
      isNull,
      reason:
          'every market presents the platform list today, and that is not a reason to move anybody',
    );
  });

  test('the market languages survive the device store', () {
    final StorefrontCountry stored = market(
        code: 'KW', languages: <String>['ar', 'en'], defaultLanguage: 'ar');
    final StorefrontCountry? readBack =
        StorefrontCountry.tryParse(stored.toJson());

    expect(readBack?.languages, <String>['ar', 'en']);
    expect(readBack?.defaultLanguage, 'ar');
    expect(readBack?.presents('AR'), isTrue,
        reason: 'the server answers locale codes; case is not a different language');
  });
}
