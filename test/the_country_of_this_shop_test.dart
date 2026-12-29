import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/utill/home_country.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app goes by the country of the shop it was built for. It went by Saudi Arabia in every shop, so an Iraqi shop that opened a second
/// country opened on Saudi Arabia, and what it sold before its shop had answered was counted in the money of another country.
void main() {
  /// Lavkoo is a shop of Saudi Arabia.
  test('this shop is a shop of its own country', () {
    expect(HomeCountry.ofThisShop.code, 'SA');
    expect(HomeCountry.ofThisShop.currency, 'SAR');
  });

  group('a shop of a country outside the Gulf', () {
    setUp(() =>
        HomeCountry.current = const HomeCountry(code: 'IQ', currency: 'IQD'));
    tearDown(() =>
        HomeCountry.current = const HomeCountry(code: 'SA', currency: 'SAR'));

    test('is on its own country before its server has answered', () async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();

      for (final bool inSeveral in <bool>[true, false]) {
        final StorefrontCountry current =
            StorefrontChoice(preferences, enabled: inSeveral).current();

        expect(current.code, 'IQ');
        expect(current.currency, 'IQD');
      }
    });

    test('may sell there and nowhere else until its server says so', () {
      expect(<String>[
        for (final StorefrontCountry known in StorefrontCountry.all)
          if (known.sellable) known.code,
      ], <String>[
        'IQ'
      ]);
      expect(StorefrontCountry.all, hasLength(7));
      expect(
          StorefrontCountry.tryParse(<String, Object?>{'country': 'SA'})!
              .sellable,
          isFalse);
    });

    test('counts a sale in its own money before anything is known', () {
      expect(PriceConverter.analyticsCurrencyCode(null), 'IQD');
    });
  });

  test('a shop of the Gulf is one of the six and no seventh', () {
    addTearDown(() =>
        HomeCountry.current = const HomeCountry(code: 'SA', currency: 'SAR'));
    HomeCountry.current = const HomeCountry(code: 'KW', currency: 'KWD');

    expect(StorefrontCountry.all, hasLength(6));
    expect(StorefrontCountry.defaultCountry.code, 'KW');
    expect(StorefrontCountry.defaultCountry.path, '/kw');
  });
}
