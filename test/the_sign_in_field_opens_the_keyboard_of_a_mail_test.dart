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

import 'app_screen_harness.dart';

class _NobodySignedIn implements AuthServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #getUserEmail ||
              invocation.memberName == #getUserPassword
          ? ''
          : answeredWithNothing();
}

/// The field takes a mail or a telephone number. The keyboard of a person's name has no @, and its hint offers the customer's own name.
void main() {
  for (final language in ['ar', 'en']) {
    testWidgets('the first field of signing in is written as a mail, $language',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();

      await ScreenHarness.open(tester,
          screen: const LoginScreen(fromLogout: false),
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

      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.keyboardType, TextInputType.emailAddress);
      expect(field.autofillHints, [AutofillHints.email]);
      expect(field.textDirection, TextDirection.ltr);
    });
  }
}
