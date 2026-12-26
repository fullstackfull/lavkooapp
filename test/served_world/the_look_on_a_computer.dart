import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import '../the_apps_letters.dart';
import 'a_customer.dart';
import 'a_phone_of_the_tests.dart';
import 'served_world.dart';
import 'the_look_is_looked_at.dart';

/// `integration_test/the_look_on_a_phone.dart` on this computer, to try the walk before a phone is built for it. It takes no pictures. The world
/// has to wear a look (`SERVED_WORLD_LOOK=signature_glass`), so no run of the whole folder starts it:
///
/// `SERVED_WORLD_ADDRESS=http://127.0.0.1:8821 flutter test --dart-define=SHOP_ADDRESS=http://127.0.0.1:8821
/// --dart-define=GCC_STOREFRONTS_ENABLED=true test/served_world/the_look_on_a_computer.dart`
void main() {
  final LiveTestWidgetsFlutterBinding binding = LiveTestWidgetsFlutterBinding()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the look is looked at, page by page',
      (WidgetTester tester) async {
    expect(AppConstants.baseUrl, ServedWorld.address);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    HttpOverrides.global = OnlyThisMachine();
    await beAPhone(binding);
    await readTheAppsLetters();
    SharedPreferences.setMockInitialValues(<String, Object>{'intro': false});
    await Firebase.initializeApp();

    await lookAtTheLook(tester, _OnlyLooking());
  }, timeout: const Timeout(Duration(minutes: 15)));
}

class _OnlyLooking extends AWitness {
  @override
  Future<void> photograph(ACustomer customer, String name) async {
    debugPrint('picture $name');
    await customer.wait(1000);
  }

  @override
  Future<void> still(ACustomer customer, {required bool isStill}) async {
    customer.tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: isStill);
    await customer.wait(500);
  }

  @override
  void note(String name, Map<String, Object?> measured) =>
      debugPrint('$name $measured');
}
