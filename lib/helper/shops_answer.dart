import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';

/// Whether what the app asked of the shop last was answered. A page that waits for an answer that will not come says so by it, and offers
/// to ask again, instead of drawing its waiting places for ever.
class ShopsAnswer {
  const ShopsAnswer._();

  /// The word of what stands in the way, or null while the shop answers.
  static final ValueNotifier<String?> trouble = ValueNotifier(null);

  static void came() => trouble.value = null;

  static void failed(DioException error) {
    if (error.type == DioExceptionType.cancel) return;
    if (ApiErrorHandler.neverAnswered(error)) {
      trouble.value = 'no_internet_connection';
    } else if ((error.response?.statusCode ?? 0) < 500) {
      trouble.value = null;
    } else if (error.requestOptions.method == 'GET') {
      trouble.value = 'internal_server_error';
    }
  }
}
