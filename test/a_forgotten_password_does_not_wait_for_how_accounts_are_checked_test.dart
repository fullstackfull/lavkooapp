import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/screens/forget_password_screen.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';

import 'app_screen_harness.dart';

/// A shop may take new accounts without checking their telephone or their mail, and send a code to whoever has forgotten the password all
/// the same: the website does. The app refused before it had asked.
void main() {
  testWidgets('a shop that checks no new account still sends a code',
      (tester) async {
    final asked = await _ask(tester, answersBy: 'phone');

    expect(asked, <(String, String)>[('+966512345678', 'phone')]);
  });

  for (final way in <String?>[null, '', 'off']) {
    testWidgets('a shop that answers none ("$way") says so', (tester) async {
      final asked = await _ask(tester, answersBy: way);

      expect(asked, isEmpty);
      expect(find.text(words('en', 'forgot_password_configuration_is_not')),
          findsOneWidget);
    });
  }
}

/// What the shop was asked for a telephone number, where it checks new accounts in no way.
Future<List<(String, String)>> _ask(WidgetTester tester,
    {required String? answersBy}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final preferences = await SharedPreferences.getInstance();
  final door = _Door();

  await ScreenHarness.open(tester,
      screen: ForgetPasswordScreen(key: UniqueKey()),
      screenSize: const Size(390, 844),
      config: ConfigModel.fromJson(<String, dynamic>{
        'country_code': 'SA',
        'forgot_password_verification': answersBy,
        'customer_verification': <String, dynamic>{
          'status': 0,
          'phone': 0,
          'email': 0,
          'firebase': 0,
        },
      }),
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthController>(
            create: (_) => AuthController(authServiceInterface: door)),
        ChangeNotifierProvider<LocalizationController>(
            create: (_) => LocalizationController(
                sharedPreferences: preferences, dioClient: null)),
      ]);
  await tester.enterText(find.byType(TextFormField), '512345678');
  await tester.pump();
  await tester.tap(find.byType(CustomButton));
  await tester.pump(const Duration(milliseconds: 400));
  addTearDown(() => tester.pumpAndSettle(const Duration(seconds: 5)));

  return door.asked;
}

class _Door implements AuthServiceInterface {
  final List<(String, String)> asked = <(String, String)>[];

  @override
  Future<dynamic> forgetPassword(String identity, String type) async {
    asked.add((identity, type));

    return ApiResponseModel<dynamic>.withError('Nobody of this shop.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}
