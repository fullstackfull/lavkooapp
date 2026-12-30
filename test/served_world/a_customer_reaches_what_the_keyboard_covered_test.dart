import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';

import '../app_screen_harness.dart';
import 'a_customer.dart';

/// Hears who wants to sign in, and has no answer yet.
class _SomebodyAtTheDoor implements AuthServiceInterface {
  final List<String?> asked = <String?>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #login) {
      asked.add(invocation.positionalArguments.first as String?);
      return Completer<ApiResponseModel>().future;
    }
    return invocation.memberName == #getUserEmail ||
            invocation.memberName == #getUserPassword
        ? ''
        : answeredWithNothing();
  }
}

/// The screen of the phone the walk is done on, in the measure of the app.
const Size _phone = Size(393, 851);
const double _keyboard = 300;

/// A slow phone brings its keyboard when the customer has already looked for the button. The page is shorter then and the button lies below
/// its end: somebody holding the phone moves the page and touches it. Nobody touches the keyboard instead and says that they signed in.
void main() {
  for (final int late in <int>[0, 200, 400, 600, 800, 1000]) {
    testWidgets('a keyboard that comes $late ms after the look for the button',
        (tester) async {
      final door = _SomebodyAtTheDoor();
      await _openTheDoor(tester, door);
      final customer = ACustomer(tester);
      final fields = find.byType(TextField);
      await customer.write(fields, 'customer@world.test');
      await customer.write(fields, 'a-long-password', at: 1);

      Timer(Duration(milliseconds: late), () {
        tester.view.viewInsets =
            FakeViewPadding(bottom: _keyboard * tester.view.devicePixelRatio);
      });
      await customer.tap(find.text(customer.words('login')));

      expect(door.asked, <String>['customer@world.test']);
    });
  }

  testWidgets('what nothing brings into reach is told, not passed over',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: IgnorePointer(child: Center(child: Text('covered')))));

    await expectLater(ACustomer(tester).tap(find.text('covered')),
        throwsA(isA<TestFailure>()));
  });
}

Future<void> _openTheDoor(WidgetTester tester, _SomebodyAtTheDoor door) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final preferences = await SharedPreferences.getInstance();

  await ScreenHarness.open(tester,
      screen: const LoginScreen(),
      locale: const Locale('ar'),
      screenSize: _phone,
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
            create: (_) => AuthController(authServiceInterface: door)),
        ChangeNotifierProvider<LocalizationController>(
            create: (_) => LocalizationController(
                sharedPreferences: preferences, dioClient: null)),
      ]);
}
