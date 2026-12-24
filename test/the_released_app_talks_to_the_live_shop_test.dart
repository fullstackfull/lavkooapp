import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// A build may be pointed at a server of the tests with `--dart-define=SHOP_ADDRESS=…`. One that names nothing, as the release does, is the live shop's.
void main() {
  test('a build that names no server is the live shop\'s', () {
    expect(AppConstants.baseUrl, 'https://lavkoo.com');
  }, skip: const bool.hasEnvironment('SHOP_ADDRESS'));
}
