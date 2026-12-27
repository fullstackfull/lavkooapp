import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';

/// Without a network the pages of the app drew their waiting places for ever, and what was not read was said to be missing or zero.
void main() {
  DioException fault(DioExceptionType type, {int? status, String of = 'GET'}) {
    final request = RequestOptions(path: '/api/v1/any', method: of);
    return DioException(
        requestOptions: request,
        type: type,
        response: status == null
            ? null
            : Response(requestOptions: request, statusCode: status));
  }

  tearDown(ShopsAnswer.came);

  test('a request that nobody answers is a missing connection', () {
    ShopsAnswer.failed(fault(DioExceptionType.connectionError));
    expect(ShopsAnswer.trouble.value, 'no_internet_connection');
  });

  test('a shop that breaks while it is read from is a fault', () {
    ShopsAnswer.failed(fault(DioExceptionType.badResponse, status: 500));
    expect(ShopsAnswer.trouble.value, 'internal_server_error');
  });

  test('a refusal, a request given up and an answer are none', () {
    ShopsAnswer.failed(fault(DioExceptionType.badResponse, status: 403));
    expect(ShopsAnswer.trouble.value, isNull);

    ShopsAnswer.failed(fault(DioExceptionType.cancel));
    expect(ShopsAnswer.trouble.value, isNull);

    ShopsAnswer.failed(fault(DioExceptionType.connectionTimeout));
    ShopsAnswer.came();
    expect(ShopsAnswer.trouble.value, isNull);
  });

  test('a write that failed says so where it was made, not over the page', () {
    ShopsAnswer.failed(
        fault(DioExceptionType.badResponse, status: 500, of: 'POST'));
    expect(ShopsAnswer.trouble.value, isNull);
  });
}
