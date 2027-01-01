import 'dart:convert';
import 'dart:io';

import 'package:syriapharmacy/features/checkout/domain/email_with_the_payment.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/domain/repositories/order_details_repository_interface.dart';
import 'package:syriapharmacy/helper/digital_file_address.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'dart:async';
import 'package:provider/provider.dart';

class OrderDetailsRepository implements OrderDetailsRepositoryInterface {
  final DioClient? dioClient;
  OrderDetailsRepository({required this.dioClient});

  @override
  Future<ApiResponseModel> get(String orderID) async {
    try {
      final response =
          await dioClient!.get(AppConstants.orderDetailsUri + orderID);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getOrderFromOrderId(String orderID) async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.getOrderFromOrderId}$orderID&guest_id=${Provider.of<AuthController>(Get.context!, listen: false).getGuestToken()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> downloadDigitalProduct(int orderDetailsId) async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.downloadDigitalProduct}$orderDetailsId?guest_id=${Provider.of<AuthController>(Get.context!, listen: false).getGuestToken()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendOtpForDigitalProduct(int orderId) async {
    try {
      final response = await dioClient!.post(
          AppConstants.otpVResendForDigitalProduct,
          data: {'order_details_id': orderId, 'guest_id': _guestId()});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> otpVerificationForDigitalProduct(
      int orderId, String otp) async {
    try {
      final response = await dioClient!.get(
        '${AppConstants.otpVerificationForDigitalProduct}?order_details_id=$orderId&otp=$otp&guest_id=1',
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> trackYourOrder(
      String orderId, String phoneNumber) async {
    try {
      final response = await dioClient!.post(AppConstants.orderTrack,
          data: {'order_id': orderId, 'phone_number': phoneNumber});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<ApiResponseModel> reorder(String orderId) async {
    try {
      final response = await dioClient!.post(AppConstants.reorder, data: {
        'order_id': orderId,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getTrackOrderDetailsId(String orderID) async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.orderDetailsTrack}$orderID&guest_id=${Provider.of<AuthController>(Get.context!, listen: false).getGuestToken()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }

  @override
  Future getOrderInvoice(String orderID) async {
    try {
      final response =
          await dioClient!.get('${AppConstants.generateInvoice}$orderID');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  /// Fetches a digital file the buyer has paid for.
  ///
  /// It carried NOTHING, which was unnoticed only because the platform answered a public storage address. While
  /// `DIGITAL_FILES_PRIVATE` is on the address is this app's own authenticated route behind `apiGuestCheck`, so a buyer who had paid
  /// got a 401 instead of their file. [DigitalFileAddress] decides what goes with the fetch and, just as importantly, what does not:
  /// a public address, a bucket, a CDN or another host is fetched with no identity of ours, exactly as before.
  @override
  Future<HttpClientResponse> productDownload(String? url) async {
    final String? address = DigitalFileAddress.addressFor(
      url,
      baseUrl: AppConstants.baseUrl,
      token: _ownToken(),
      guestId: _guestId(),
    );
    final Map<String, String> headers = DigitalFileAddress.headersFor(
      url,
      baseUrl: AppConstants.baseUrl,
      token: _ownToken(),
    );

    HttpClient client = HttpClient();
    final response =
        await client.getUrl(Uri.parse(onlyHttps(address ?? '$url'))).then(
      (HttpClientRequest request) {
        headers.forEach(request.headers.set);
        return request.close();
      },
    );
    return response;
  }

  /// The customer's own session token, or null when nobody is signed in. Trimmed to null rather than passed as an empty string, because
  /// `Bearer ` with nothing after it is a header that says there is a credential.
  String? _ownToken() {
    final String token =
        Provider.of<AuthController>(Get.context!, listen: false).getUserToken();

    return token.trim().isEmpty ? null : token;
  }

  /// The basket identity of a guest, which is the only identity a guest buyer of a digital product has.
  String? _guestId() =>
      Provider.of<AuthController>(Get.context!, listen: false).getGuestToken();

  /// A guest is asked for the number their order was placed under.
  String? get _guest =>
      Provider.of<AuthController>(Get.context!, listen: false).getGuestToken();

  @override
  Future<ApiResponseModel> duePaymentByCod(
      int orderId, String paymentMethod, String? bringChangeAmount) async {
    try {
      final response =
          await dioClient!.post(AppConstants.duePaymentByCodUri, data: {
        'order_id': orderId,
        'payment_method': paymentMethod,
        'bring_change_amount': bringChangeAmount,
        ...EmailWithThePayment.fields,
        'guest_id': _guest,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> duePaymentByDigitalPayment(
      int orderId,
      String paymentMethod,
      String? guestId,
      String? orderDuePaymentNote,
      String? currencyCode,
      {String? paymentSeen}) async {
    try {
      final response =
          await dioClient!.post(AppConstants.duePaymentByDigitalPayment, data: {
        'order_id': orderId,
        'payment_method': paymentMethod,
        'guest_id': guestId,
        'payment_platform': 'app',
        'order_due_payment_note': orderDuePaymentNote,
        'payment_request_from': 'app',
        'current_currency_code': currencyCode,
        ...EmailWithThePayment.fields,
        if (paymentSeen != null) 'payment_seen': paymentSeen,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> duePaymentByOfflinePayment(
      int orderId, String paymentMethod, String? orderDueNote, String? methodId,
      {Map<String, String> written = const {}}) async {
    try {
      final response =
          await dioClient!.post(AppConstants.duePaymentByOfflinePayment, data: {
        'order_id': orderId,
        'payment_method': paymentMethod,
        'order_due_payment_note': orderDueNote,
        'method_id': methodId,
        'method_informations': base64.encode(utf8.encode(jsonEncode(written))),
        ...EmailWithThePayment.fields,
        'guest_id': _guest,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> duePaymentByWallet(
      int orderId, String paymentMethod) async {
    try {
      final response = await dioClient!.post(AppConstants.duePaymentByWallet,
          data: <String, dynamic>{
            'order_id': orderId,
            'payment_method': paymentMethod,
            ...EmailWithThePayment.fields,
          });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  // @override
  // Future<ApiResponseModel> duePaymentByOfflinePayment(int orderId, String paymentMethod, String? orderDuePaymentNote, String? methodId) async {
  //   try {
  //     final response = await dioClient!.post(AppConstants.duePaymentByDigitalPayment,
  //       data: {
  //         'order_id': orderId,
  //         'payment_method': paymentMethod,
  //         'order_due_payment_note': orderDuePaymentNote,
  //         'method_id' : methodId,
  //       }
  //     );
  //     return ApiResponseModel.withSuccess(response);
  //   } catch (e) {
  //     return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
  //   }
  // }

  // duePaymentByOfflinePayment
}
