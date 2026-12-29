import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/utill/home_country.dart';

import '../integration_test/flutter_test_config.dart' as on_a_phone;

/// The world of the tests is a shop of Saudi Arabia. An app of another country would ask it for pages it does not have.
void main() {
  test('a walk in the app of another country starts in Saudi Arabia', () async {
    final before = HomeCountry.current;
    addTearDown(() => HomeCountry.current = before);
    HomeCountry.current = const HomeCountry(code: 'IQ', currency: 'IQD');

    String? country;
    await on_a_phone
        .testExecutable(() async => country = HomeCountry.current.code);

    expect(country, 'SA');
  });
}
