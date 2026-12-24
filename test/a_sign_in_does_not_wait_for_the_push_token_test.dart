import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/model/response_model.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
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
}

class _AnsweringAuthService implements AuthServiceInterface {
  bool phoneWasNamed = false;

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
    return Completer<dynamic>().future;
  }

  @override
  Future<void> saveUserToken(String token) async {}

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
