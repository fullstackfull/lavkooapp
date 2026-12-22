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
      reason:
          'keeping it means changing nothing, which is what a customer notices if it is got wrong',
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

  test('a market that presents a list but names no default gives its first',
      () {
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

  // Not "change nothing", which is what this object's doc clause claimed until 2026-12-04: there is no language to keep, so the market's
  // own answer is the only one there is. Pinned in both shapes because the sentence has been wrong once, and because a caller that
  // defaulted its reader to null would then move every customer on every switch -- see StorefrontSwitcher, which skips the step instead.
  group('a customer reading nothing takes the market\'s own answer', () {
    test('its default, where it names one it presents', () {
      expect(
        choice.languageFor(
          market: market(
              code: 'KW',
              languages: <String>['ar', 'en'],
              defaultLanguage: 'en'),
          reading: null,
        ),
        'en',
      );
    });

    // NOT the first listed language, which is what a customer reading something the market does not present gets (the case above this
    // group). The difference is deliberate and is the reason both are pinned: the first-listed fallback exists to get a customer OFF a
    // language the market does not present, and a customer reading nothing is not on one.
    test('nothing, where it names no default it presents', () {
      expect(
        choice.languageFor(
          market: market(code: 'KW', languages: <String>['en', 'ar']),
          reading: null,
        ),
        isNull,
      );
      expect(
        choice.languageFor(
          market: market(
              code: 'KW',
              languages: <String>['en', 'ar'],
              defaultLanguage: 'tr'),
          reading: null,
        ),
        isNull,
        reason: 'a default the market does not itself present is no default',
      );
    });

    test('and an empty or blank reading is the same as none', () {
      for (final String? reading in <String?>[null, '', '   ']) {
        expect(
          choice.languageFor(
            market: market(
                code: 'KW',
                languages: <String>['ar', 'en'],
                defaultLanguage: 'ar'),
            reading: reading,
          ),
          'ar',
          reason: 'reading ${reading == null ? 'null' : '"$reading"'}',
        );
      }
    });

    test('but a market that presents no list still changes nothing', () {
      expect(choice.languageFor(market: market(code: 'SA'), reading: null),
          isNull);
    });
  });

  test('the market languages survive the device store', () {
    final StorefrontCountry stored = market(
        code: 'KW', languages: <String>['ar', 'en'], defaultLanguage: 'ar');
    final StorefrontCountry? readBack =
        StorefrontCountry.tryParse(stored.toJson());

    expect(readBack?.languages, <String>['ar', 'en']);
    expect(readBack?.defaultLanguage, 'ar');
    expect(readBack?.presents('AR'), isTrue,
        reason:
            'the server answers locale codes; case is not a different language');
  });
}
