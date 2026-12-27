import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';

/// An address of Saudi Arabia was sent as "العربية السعودية", which the shop took for no country of its own: the chosen region, city and
/// National Address were lost without a word.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CountryCodeHelper.readShopNames);

  test('every market is named in the words of the shop', () {
    for (final market in StorefrontCountry.all) {
      final written = CountryCode.fromCountryCode(market.code).name!;
      expect(CountryCodeHelper.shopNameOf(written),
          matches(RegExp(r'^[A-Z][A-Za-z ]+$')),
          reason: market.code);
    }
    expect(CountryCodeHelper.shopNameOf('العربية السعودية'), 'Saudi Arabia');
  });

  test('a name the shop gave itself is left alone', () {
    expect(CountryCodeHelper.shopNameOf('Saudi Arabia'), 'Saudi Arabia');
    expect(CountryCodeHelper.shopNameOf('KSA'), 'KSA');
  });
}
