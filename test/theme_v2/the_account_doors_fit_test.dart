import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';

import '../app_screen_harness.dart';
import '../the_apps_letters.dart';

class _NobodySignedIn implements AuthServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #getUserEmail ||
              invocation.memberName == #getUserPassword
          ? ''
          : answeredWithNothing();
}

/// The words beside each other on the sign-in page go under each other where they do not fit, instead of over the edge.
void main() {
  setUpAll(readTheAppsLetters);

  for (final (double width, double text) in <(double, double)>[
    (320, 1),
    (320, 1.3),
    (390, 1.3)
  ]) {
    for (final String language in <String>['ar', 'en']) {
      testWidgets('the sign-in page fits $width wide in $language at $text',
          (WidgetTester tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = text;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences preferences =
            await SharedPreferences.getInstance();

        await ScreenHarness.open(tester,
            screen: const LoginScreen(fromLogout: false),
            screenSize: Size(width, 844),
            locale: Locale(language),
            config: ConfigModel.fromJson(<String, dynamic>{
              'country_code': 'SA',
              'customer_login': <String, dynamic>{
                'login_option': <String, dynamic>{
                  'manual_login': 1,
                  'otp_login': 0,
                  'social_login': 0,
                },
                'social_media_login_options': <String, dynamic>{},
              },
            }),
            providers: <SingleChildWidget>[
              ChangeNotifierProvider<AuthController>(
                  create: (_) =>
                      AuthController(authServiceInterface: _NobodySignedIn())),
              ChangeNotifierProvider<LocalizationController>(
                  create: (_) => LocalizationController(
                      sharedPreferences: preferences, dioClient: null)),
            ]);

        expect(tester.takeException(), isNull);
        expect(find.text(words(language, 'signup_here')), findsOneWidget);
      });
    }
  }
}
