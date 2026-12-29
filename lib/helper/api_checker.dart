import 'dart:developer';

import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/model/error_response.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ApiChecker {
  /// Tells the customer what the shop refused, and signs out whoever is no longer known to it.
  ///
  /// Where [isQuiet] the page says by itself what did not come, or can do without it: a passing word would only lie over it.
  static void checkApi(ApiResponseModel apiResponse,
      {bool firebaseResponse = false, bool isQuiet = false}) {
    // It comes as words, or as what the shop wrote, which says its first reason.
    final String reason = apiResponse.error?.toString() ?? '';
    if (reason.isEmpty) return;

    if (reason == "Failed to load data - status code: 401") {
      Provider.of<AuthController>(Get.context!, listen: false)
          .clearSharedData();
    } else if (isQuiet) {
      return;
    } else if (apiResponse.response?.statusCode == 500) {
      showCustomSnackBarWidget(
          getTranslated('internal_server_error', Get.context!), Get.context!,
          snackBarType: SnackBarType.error);
    } else if (apiResponse.response?.statusCode == 503) {
      showCustomSnackBarWidget(
          apiResponse.response?.data['message'], Get.context!,
          snackBarType: SnackBarType.error);
    } else {
      log("API_RESPONSE.ERROR$reason");
      showCustomSnackBarWidget(
          firebaseResponse ? reason.replaceAll('_', ' ') : reason, Get.context!,
          snackBarType: SnackBarType.error);
    }
  }

  /// What the shop refused, with a reason in it whatever it sent: whoever asks shows the first.
  static ErrorResponse getError(ApiResponseModel apiResponse) {
    final Object? body = apiResponse.response?.data;
    final Object? refusal = body is Map
        ? ErrorResponse.fromJson(Map<String, dynamic>.from(body))
        : apiResponse.error;
    if (refusal is ErrorResponse && '$refusal'.isNotEmpty) return refusal;

    final reason =
        '${apiResponse.error ?? (body is Map ? body['message'] : null) ?? ''}';
    return ErrorResponse(errors: [
      Errors(
          code: '',
          message: reason.isNotEmpty
              ? reason
              : getTranslated('internal_server_error', Get.context!))
    ]);
  }
}
