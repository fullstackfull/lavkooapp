import 'dart:async';

import 'package:syriapharmacy/utill/home_country.dart';

/// Every file of tests starts through here. The suite is written for a shop of Saudi Arabia, and a shop of another country runs it as one;
/// what the shop itself says is held by `the_country_of_this_shop_test.dart`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  HomeCountry.current = const HomeCountry(code: 'SA', currency: 'SAR');
  await testMain();
}
