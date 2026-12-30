import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/model/error_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/services/auth_service_interface.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/helper/api_checker.dart';

import 'app_screen_harness.dart';

/// A refusal with a status of its own (a form that was not filled in answers 422) reaches the app as what the shop wrote and not as a
/// sentence. Reading it stopped the code that asked: its button went on turning, and nobody was told why.
void main() {
  test('the reason a field was refused for is read', () {
    expect(
        '${_read(422, <String, dynamic>{
              'message': 'The given data was invalid.',
              'errors': <String, dynamic>{
                'email': <String>['This address has an account.', 'And more.'],
                'phone': <String>['Write a number.'],
              },
            })}',
        'This address has an account.');
  });

  test('a refusal with no word in it is told as one that did not come', () {
    expect(
        _read(422, <String, dynamic>{
          'errors': <Object>[
            <String, dynamic>{'code': 'x'}
          ],
        }),
        'Failed to load data - status code: 422');
  });

  test('whoever asked is answered where the refusal cannot be read', () {
    // Nobody can be signed out where no screen of the app stands.
    expect(_read(401, <String, dynamic>{'message': 'Sign in.'}),
        'Unexpected error occured');
  });

  testWidgets('a refusal that comes as the shop wrote it is told',
      (tester) async {
    await _open(tester);

    ApiChecker.checkApi(ApiResponseModel<dynamic>.withError(_refusal));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(_reason), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('there is a reason to show whatever was refused', (tester) async {
    await _open(tester);
    String? reasonOf(ApiResponseModel<dynamic> answer) =>
        ApiChecker.getError(answer).errors!.first.message;

    expect(reasonOf(ApiResponseModel<dynamic>.withError(_refusal)), _reason);
    expect(reasonOf(ApiResponseModel<dynamic>.withError(_reason)), _reason);
    expect(reasonOf(answered(<String, dynamic>{'message': _reason})), _reason);
    expect(reasonOf(ApiResponseModel<dynamic>.withError('')),
        words('en', 'internal_server_error'));
  });

  testWidgets('a sign-in that is refused so comes to its end', (tester) async {
    final account = await _open(tester);

    final answer = await account.login(
        'customer@example.test', 'not it', 'email', FromPage.login);
    await tester.pump(const Duration(milliseconds: 400));

    expect((answer.isSuccess, answer.message), (false, _reason));
    expect(account.isLoading, isFalse);
    expect(find.text(_reason), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('a code that is not sent says why', (tester) async {
    final account = await _open(tester);

    final answer = await account.sendOtpToPhone('5', '');

    expect((answer.isSuccess, answer.message), (false, _reason));
    expect(account.isPhoneNumberVerificationButtonLoading, isFalse);
  });
}

const String _reason = 'This number has an account.';

final ErrorResponse _refusal =
    ErrorResponse(errors: <Errors>[Errors(code: 'phone', message: _reason)]);

Object? _read(int status, Object? body) {
  final asked = RequestOptions(path: '/api/v1/auth/login');

  return ApiErrorHandler.getMessage(DioException(
      requestOptions: asked,
      type: DioExceptionType.badResponse,
      response: Response<Object?>(
          requestOptions: asked, statusCode: status, data: body)));
}

Future<AuthController> _open(WidgetTester tester) async {
  final account = AuthController(authServiceInterface: _Door());
  await ScreenHarness.open(tester,
      screen: const Scaffold(),
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthController>.value(value: account),
      ]);

  return account;
}

/// A shop that refuses everything, and says why.
class _Door implements AuthServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<dynamic>.value(ApiResponseModel<dynamic>.withError(_refusal));
}
