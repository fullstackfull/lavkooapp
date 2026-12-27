import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';

/// Some addresses refuse with `{"errors": {}}` or with one refusal that is not in a list. Neither may throw into the page that asked.
void main() {
  Object? said(int status, Object? body) {
    final asked = RequestOptions(path: '/api/v1/products/counter/none');
    return ApiErrorHandler.getMessage(DioException(
        requestOptions: asked,
        type: DioExceptionType.badResponse,
        response: Response<Object?>(
            requestOptions: asked, statusCode: status, data: body)));
  }

  test('a refusal without a reason does not throw', () {
    for (final status in [400, 403]) {
      expect(
          () => said(status, <String, dynamic>{'errors': {}}), returnsNormally);
      expect(
          () => said(status, <String, dynamic>{'errors': []}), returnsNormally);
    }
  });

  test('one refusal alone is read as one in a list is', () {
    const refusal = {'code': 'x', 'message': 'Not found'};
    expect(said(403, <String, dynamic>{'errors': refusal}), 'Not found');
    expect(
        said(403, <String, dynamic>{
          'errors': [refusal]
        }),
        'Not found');
  });
}
