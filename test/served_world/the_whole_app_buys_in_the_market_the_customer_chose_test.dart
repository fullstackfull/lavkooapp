import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'a_page_that_pays.dart';
import 'a_phone_of_the_tests.dart';
import 'served_world.dart';
import 'the_customers_walk.dart';

/// The whole app on this computer. It runs alone, with the build set for the served world:
///
/// `SERVED_WORLD_ADDRESS=http://127.0.0.1:8821 flutter test --dart-define=SHOP_ADDRESS=http://127.0.0.1:8821
/// --dart-define=GCC_STOREFRONTS_ENABLED=true test/served_world/the_whole_app_buys_in_the_market_the_customer_chose_test.dart`
void main() {
  final String? skipped = ServedWorld.skipped ??
      (AppConstants.baseUrl == ServedWorld.address
          ? null
          : 'The app is built for ${AppConstants.baseUrl}. Build it with --dart-define=SHOP_ADDRESS=<the served world>.');
  if (skipped != null) {
    // ignore: avoid_print
    print('Skipped: $skipped');
    test('the whole app buys', () {}, skip: skipped);
    return;
  }

  final LiveTestWidgetsFlutterBinding binding = LiveTestWidgetsFlutterBinding()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the whole app buys in the market the customer chose',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    HttpOverrides.global = OnlyThisMachine();
    await beAPhone(binding);
    SharedPreferences.setMockInitialValues(<String, Object>{'intro': false});
    WebViewPlatform.instance = APageThatPays();
    await Firebase.initializeApp();

    await walkFromTheHomePageToTwoOrders(tester);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
