import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/main.dart';

/// "Sign in first" is said to visitors as well. It used to clear what the app keeps beside the token, which is the name their basket is known by.
/// The same answer, and the one of a shop that is being worked on, may also arrive as a page and not as an object: reading that stopped the app.
void main() {
  Future<_Account> appOf(WidgetTester tester, {required bool signedIn}) async {
    final account = _Account(signedIn: signedIn);
    await tester.pumpWidget(ChangeNotifierProvider<AuthController>(
      create: (_) => AuthController(authServiceInterface: account),
      child: MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()),
    ));

    return account;
  }

  testWidgets('a visitor who is told to sign in keeps their basket',
      (tester) async {
    final account = await appOf(tester, signedIn: false);

    final shown = ApiErrorHandler.getMessage(
        _answerOf(401, <String, Object>{'message': 'Unauthenticated.'}));

    expect(shown, 'Unauthenticated.');
    expect(account.timesCleared, 0);
  });

  testWidgets('a customer whose sign-in has ended is signed out',
      (tester) async {
    final account = await appOf(tester, signedIn: true);

    ApiErrorHandler.getMessage(_answerOf(401, <String, Object>{
      'errors': <Object>[
        <String, Object>{'code': 'auth-001', 'message': 'Sign in again.'}
      ]
    }));

    expect(account.timesCleared, 1);
  });

  for (final int status in <int>[401, 503]) {
    testWidgets('a page in the place of an answer is read on $status',
        (tester) async {
      await appOf(tester, signedIn: false);

      expect(
          ApiErrorHandler.getMessage(
              _answerOf(status, '<html><h1>We will be back</h1></html>')),
          'Failed to load data - status code: $status');
      expect(ApiErrorHandler.getMessage(_answerOf(status, null)),
          'Failed to load data - status code: $status');
      expect(
          ApiErrorHandler.getMessage(
              _answerOf(status, <String, Object>{'message': 'Back at nine.'})),
          'Back at nine.');
    });
  }
}

DioException _answerOf(int statusCode, Object? body) {
  final request = RequestOptions(path: '/api/v1/cart');

  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(
        requestOptions: request, statusCode: statusCode, data: body),
  );
}

class _Account implements AuthServiceInterface {
  _Account({required this.signedIn});

  final bool signedIn;
  int timesCleared = 0;

  @override
  bool isLoggedIn() => signedIn;

  @override
  Future<bool> clearSharedData() async {
    timesCleared++;

    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
