import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/main.dart' as app;
import 'package:syriapharmacy/utill/app_constants.dart';

import '../test/served_world/a_customer.dart';
import '../test/served_world/served_world.dart';
import '../test/served_world/the_look_is_looked_at.dart';

/// The look on a phone. It is not named `_test`, so that a run of the whole folder leaves it alone: `scripts/ci/look-at-the-app-on-a-phone.sh`
/// starts it, reads what it says and takes the pictures it asks for.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the look is looked at, page by page',
      (WidgetTester tester) async {
    expect(ServedWorld.isOfThisMachine(Uri.parse(AppConstants.baseUrl)), isTrue,
        reason:
            'it orders, so it is refused at any shop but the one of the tests');
    HttpOverrides.global = OnlyThisMachine();
    await Firebase.initializeApp();
    await (await SharedPreferences.getInstance()).setBool('intro', false);

    await lookAtTheLook(tester, _BesideThePhone());
  }, timeout: const Timeout(Duration(minutes: 25)));
}

/// Speaks to the script on the computer through the phone's own log, and gives it the time to do what was asked.
class _BesideThePhone extends AWitness {
  int _said = 0;

  void _say(String what) => Zone.root.print('LOOK|${++_said}|$what|');

  @override
  Future<void> photograph(ACustomer customer, String name) async {
    _say('picture|$name');
    await customer.wait(2500);
  }

  @override
  Future<void> still(ACustomer customer, {required bool isStill}) async {
    _say('movement|${isStill ? 0 : 1}');
    final Stopwatch watch = Stopwatch()..start();
    while (MediaQuery.of(app.navigatorKey.currentContext!).disableAnimations !=
        isStill) {
      expect(watch.elapsed.inSeconds, lessThan(30),
          reason: 'the phone was asked to change its movements');
      await customer.wait(200);
    }
  }

  @override
  void note(String name, Map<String, Object?> measured) =>
      _say('measured|$name ${json.encode(measured)}');
}
