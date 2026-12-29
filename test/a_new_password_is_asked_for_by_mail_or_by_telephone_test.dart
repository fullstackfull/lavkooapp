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

/// The shop can choose in its panel that a forgotten password is answered by mail, and the app asked for a telephone whatever was chosen there.
void main() {
  testWidgets('an address goes to a shop that answers mails as an address',
      (tester) async {
    final door = await _open(tester, answersBy: 'email');

    await tester.enterText(find.byType(TextFormField), 'customer@example.test');
    await tester.tap(find.byType(CustomButton));
    await tester.pump();

    expect(door.asked, <(String, String)>[('customer@example.test', 'email')]);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('an address that is not one is not sent', (tester) async {
    final door = await _open(tester, answersBy: 'email');

    await tester.enterText(find.byType(TextFormField), 'customer@');
    await tester.tap(find.byType(CustomButton));
    await tester.pump();

    expect(door.asked, isEmpty);
    expect(find.text(words('en', 'enter_valid_email_address')), findsOneWidget);
  });

  for (final way in <String>['email', 'phone']) {
    testWidgets('a telephone is asked with its country where the way is $way',
        (tester) async {
      final door = await _open(tester, answersBy: way, isKnown: false);

      await tester.enterText(find.byType(TextFormField), '512345678');
      await tester.pump();
      await tester.tap(find.byType(CustomButton));
      await tester.pump();

      expect(door.asked, <(String, String)>[('+966512345678', 'phone')]);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  }

  testWidgets('a shop that answers telephones only asks for a telephone',
      (tester) async {
    final door = await _open(tester, answersBy: 'phone');

    await tester.enterText(find.byType(TextFormField), 'customer@example.test');
    await tester.tap(find.byType(CustomButton));
    await tester.pump();

    expect(door.asked, isEmpty);
    expect(find.text(words('en', 'enter_phone_number')), findsOneWidget);
  });
}

Future<_Door> _open(WidgetTester tester,
    {required String answersBy, bool isKnown = true}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final preferences = await SharedPreferences.getInstance();
  final door = _Door(isKnown: isKnown);

  await ScreenHarness.open(tester,
      screen: ForgetPasswordScreen(key: UniqueKey()),
      screenSize: const Size(390, 844),
      locale: const Locale('en'),
      config: ConfigModel.fromJson(<String, dynamic>{
        'country_code': 'SA',
        'forgot_password_verification': answersBy,
        'customer_verification': <String, dynamic>{
          'status': 1,
          'phone': 1,
          'email': 1,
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

  return door;
}

class _Door implements AuthServiceInterface {
  _Door({required this.isKnown});

  /// Whether the shop knows whoever asks. A code that was sent leads on to a page this test does not have.
  final bool isKnown;
  final List<(String, String)> asked = <(String, String)>[];

  @override
  Future<dynamic> forgetPassword(String identity, String type) async {
    asked.add((identity, type));
    if (!isKnown) {
      return ApiResponseModel<dynamic>.withError('Nobody of this shop.');
    }

    return answered(<String, dynamic>{
      'message': 'Look at your mails.',
      'type': type == 'email' ? 'sent_to_mail' : 'sent_to_phone',
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => answeredWithNothing();
}
