import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/model/response_model.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/register_model.dart';
import 'package:syriapharmacy/features/auth/domain/models/social_login_model.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/main.dart';

/// Google's push service is asked for this phone's token when a customer signs in. A phone without that service is answered after ten seconds or
/// never, and the customer, already signed in, was kept on the sign-in page all that time.
void main() {
  testWidgets('a customer whose phone never gets a push token is signed in',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(ChangeNotifierProvider<SplashController>(
      create: (_) => _ConfiguredSplash(),
      child: MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()),
    ));
    final _AnsweringAuthService service = _AnsweringAuthService();

    ResponseModel? answer;
    unawaited(AuthController(authServiceInterface: service)
        .login('customer@example.test', 'typed', 'email', FromPage.login)
        .then((ResponseModel model) => answer = model));
    await tester.pump(const Duration(seconds: 1));

    expect(answer?.isSuccess, isTrue);
    expect(service.phoneWasNamed, isTrue,
        reason: 'the notices still go to this phone');
  });

  for (final (String door, Future<void> Function(AuthController) enter)
      in <(String, Future<void> Function(AuthController))>[
    (
      'with a password',
      (it) =>
          it.login('customer@example.test', 'typed', 'email', FromPage.login)
    ),
    (
      'with a new account',
      (it) => it.registration(RegisterModel(), () {}, ConfigModel(), null, null)
    ),
    (
      'with the account of another service',
      (it) => it.socialLogin(SocialLoginModel(medium: 'google'),
          ([a, b, c, d, e, f, g, h, i, j, k]) {}, null, null)
    ),
  ]) {
    testWidgets('$door the phone is named only after the sign-in is kept',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences settings = await SharedPreferences.getInstance();
      await tester.pumpWidget(MultiProvider(
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<SplashController>(
              create: (_) => _ConfiguredSplash()),
          ChangeNotifierProvider<LocalizationController>(
              create: (_) => LocalizationController(
                  sharedPreferences: settings, dioClient: null)),
        ],
        child: MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()),
      ));
      final _AnsweringAuthService service = _AnsweringAuthService()
        ..timeToKeep = const Duration(seconds: 2);

      // This app has no pages to go on to.
      Object? stopped;
      unawaited(enter(AuthController(authServiceInterface: service))
          .then((_) {}, onError: (Object error) => stopped = error));
      await tester.pump(const Duration(seconds: 1));
      expect(service.done, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(service.done.toSet().toList(), <String>['kept', 'named']);
      expect(service.done.where((String one) => one == 'kept').length,
          service.done.where((String one) => one == 'named').length);
      if (stopped != null) expect('$stopped', contains('GoRouter'));
      expect(service.done.first, 'kept');
      for (int at = 1; at < service.done.length; at += 2) {
        expect(service.done.sublist(at - 1, at + 1), <String>['kept', 'named']);
      }
    });
  }
}

class _AnsweringAuthService implements AuthServiceInterface {
  bool phoneWasNamed = false;

  /// What was finished, in its order, and how long the phone needs to keep the pass.
  final List<String> done = <String>[];
  Duration timeToKeep = Duration.zero;

  @override
  Future<dynamic> registration(Map<String, dynamic> body) =>
      login(null, null, null);

  @override
  Future<dynamic> socialLogin(Map<String, dynamic> body) =>
      login(null, null, null);

  @override
  Future<dynamic> setLanguageCode(String languageCode) =>
      login(null, null, null);

  @override
  Future<dynamic> login(
          String? userInput, String? password, String? type) async =>
      ApiResponseModel.withSuccess(Response<dynamic>(
        requestOptions: RequestOptions(path: '/api/v1/auth/login'),
        statusCode: 200,
        data: <String, dynamic>{'message': 'ok', 'token': 'any'},
      ));

  @override
  Future<dynamic> updateDeviceToken() {
    phoneWasNamed = true;
    done.add('named');
    return Completer<dynamic>().future;
  }

  @override
  Future<void> saveUserToken(String token) async {
    await Future<void>.delayed(timeToKeep);
    done.add('kept');
  }

  @override
  Future<bool> clearGuestId() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ConfiguredSplash extends SplashController {
  _ConfiguredSplash() : super(splashServiceInterface: null);

  @override
  ConfigModel get configModel => ConfigModel();
}
