import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:syriapharmacy/features/checkout/domain/email_with_the_payment.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository_interface.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'dart:async';
import 'package:provider/provider.dart';

class CheckoutRepository implements CheckoutRepositoryInterface {
  final DioClient? dioClient;
  CheckoutRepository({required this.dioClient});

  @override
  Future<ApiResponseModel> cashOnDeliveryPlaceOrder({
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    bool? isCheckCreateAccount,
    String? password,
    double? cashChangeAmount,
    String? currentCurrencyCode,
    String? idempotencyKey,
    String? acceptedDocuments,
    Map<String, String> marketingConsent = const <String, String>{},
  }) async {
    try {
      // Build query parameters map
      final Map<String, dynamic> queryParams = {
        'address_id': addressID,
        'coupon_code': couponCode,
        'coupon_discount': couponDiscountAmount.toString(),
        'billing_address_id': billingAddressId,
        'order_note': orderNote,
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
            .getGuestToken(),
        'is_guest':
        '${Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn() ? 0 : 1}',
        'is_check_create_account': (isCheckCreateAccount ?? false) ? 1 : 0,
        'password': password,
        'bring_change_amount': cashChangeAmount,
        'current_currency_code': currentCurrencyCode,
        ...EmailWithThePayment.fields,
        ...marketingConsent,
      };

      // The legal texts this checkout showed, so the server can record what the customer agreed to (GCC-11, J-15). Absent unless the
      // customer accepted and the shop has such pages, so a request this app sends today is unchanged.
      if (acceptedDocuments != null && acceptedDocuments.isNotEmpty) {
        queryParams['accepted_documents'] = acceptedDocuments;
      }

      // Nothing of this map is logged. It carries the guest-checkout password in the clear, and
      // debugPrint reaches logcat/oslog in a release build, where any process with log access can
      // read it. The gateway hand-off at :168 sends the same field and is likewise never printed.
      final response = await dioClient!.get(AppConstants.orderPlaceUri,
          queryParameters: queryParams, options: _attempt(idempotencyKey));
      return _whatBecameOfTheOrder(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e),
          unanswered: ApiErrorHandler.leavesTheOrderOpen(e));
    }
  }

  /// A page or half an answer that came with a 200 says nothing about the order.
  ApiResponseModel _whatBecameOfTheOrder(Response response) =>
      ApiResponseModel(response, null, true,
          unanswered: !ApiErrorHandler.isTheShopsClearAnswer(response));

  /// Marks a placement request as one attempt, so a retry of it is not a second order.
  ///
  /// The header is additive: a server that does not know it places the order exactly as it does
  /// today, which is what keeps already-published builds working. A server that does know it returns
  /// the first attempt's answer instead of creating a second order.
  Options? _attempt(String? idempotencyKey) =>
      (idempotencyKey == null || idempotencyKey.isEmpty)
          ? null
          : Options(headers: {'Idempotency-Key': idempotencyKey});

  /// What the shop quotes for customs duty on this basket, for the address the customer is checking out with (H1-09).
  ///
  /// Null in the answer for a basket that crosses no border, which is every basket a one-country shop takes, so the screen draws no line.
  @override
  Future<ApiResponseModel> customsDuty(String? addressId) async {
    try {
      final response = await dioClient!.get('${AppConstants.customsDutyUri}?address_id=${addressId ?? ''}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e), unanswered: ApiErrorHandler.neverAnswered(e));
    }
  }

  @override
  Future<ApiResponseModel> offlinePaymentPlaceOrder(
      String? addressID,
      String? couponCode,
      String? couponDiscountAmount,
      String? billingAddressId,
      String? orderNote,
      List<String?> typeKey,
      List<String> typeValue,
      int? id,
      String name,
      String? paymentNote,
      bool? isCheckCreateAccount,
      String? password,
      String? idempotencyKey,
      {String? acceptedDocuments,
      Map<String, String> marketingConsent = const <String, String>{}}) async {
    try {
      Map<String?, String> fields = {};
      Map<String?, String> info = {};
      for (var i = 0; i < typeKey.length; i++) {
        info.addAll(<String?, String>{typeKey[i]: typeValue[i]});
      }

      int isCheckAccount = isCheckCreateAccount! ? 1 : 0;
      fields.addAll(<String, String>{
        "method_informations": base64.encode(utf8.encode(jsonEncode(info))),
        'method_name': name,
        'method_id': id.toString(),
        'payment_note': paymentNote ?? '',
        'address_id': addressID ?? '',
        'coupon_code': couponCode ?? "",
        'coupon_discount': couponDiscountAmount ?? '',
        'billing_address_id': billingAddressId ?? '',
        'order_note': orderNote ?? '',
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
            .getGuestToken() ??
            '',
        'is_guest': Provider.of<AuthController>(Get.context!, listen: false)
            .isLoggedIn()
            ? '0'
            : '1',
        'is_check_create_account': isCheckAccount.toString(),
        'password': password ?? '',
        ...EmailWithThePayment.fields,
        ...marketingConsent,
      });
      if (acceptedDocuments != null && acceptedDocuments.isNotEmpty) {
        fields['accepted_documents'] = acceptedDocuments;
      }
      Response response = await dioClient!.post(AppConstants.offlinePayment,
          data: fields, options: _attempt(idempotencyKey));
      return _whatBecameOfTheOrder(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e),
          unanswered: ApiErrorHandler.leavesTheOrderOpen(e));
    }
  }

  @override
  Future<ApiResponseModel> walletPaymentPlaceOrder(
      String? addressID,
      String? couponCode,
      String? couponDiscountAmount,
      String? billingAddressId,
      String? orderNote,
      bool? isCheckCreateAccount,
      String? password,
      String? idempotencyKey,
      {String? acceptedDocuments}) async {
    int isCheckAccount = isCheckCreateAccount! ? 1 : 0;
    try {
      final response = await dioClient!.get(
        '${AppConstants.walletPayment}?address_id=$addressID&coupon_code=$couponCode&coupon_discount=$couponDiscountAmount&billing_address_id=$billingAddressId&order_note=$orderNote&guest_id=${Provider.of<AuthController>(Get.context!, listen: false).getGuestToken()}&is_guest=${Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn() ? 0 : 1}&is_check_create_account=$isCheckAccount&password=$password${(acceptedDocuments == null || acceptedDocuments.isEmpty) ? '' : '&accepted_documents=${Uri.encodeQueryComponent(acceptedDocuments)}'}${EmailWithThePayment.inTheAddress}',
        options: _attempt(idempotencyKey),
      );
      return _whatBecameOfTheOrder(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e),
          unanswered: ApiErrorHandler.leavesTheOrderOpen(e));
    }
  }

  @override
  Future<ApiResponseModel> offlinePaymentList() async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.offlinePaymentList}?guest_id=${Provider.of<AuthController>(Get.context!, listen: false).getGuestToken()}&is_guest=${!Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> digitalPaymentPlaceOrder(
      String? orderNote,
      String? customerId,
      String? addressId,
      String? billingAddressId,
      String? couponCode,
      String? couponDiscount,
      String? paymentMethod,
      bool? isCheckCreateAccount,
      String? password,
      {String? acceptedDocuments,
      Map<String, String> marketingConsent = const <String, String>{},
      String? paymentSeen,
      String? paymentPlan}) async {
    try {
      int isCheckAccount = isCheckCreateAccount! ? 1 : 0;
      final response =
      await dioClient!.post(AppConstants.digitalPayment, data: {
        "order_note": orderNote,
        "customer_id": customerId,
        "address_id": addressId,
        "billing_address_id": billingAddressId,
        "coupon_code": couponCode,
        "coupon_discount": couponDiscount,
        "payment_platform": "app",
        "payment_method": paymentMethod,
        "callback": null,
        "payment_request_from": "app",
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
            .getGuestToken(),
        'is_guest': !Provider.of<AuthController>(Get.context!, listen: false)
            .isLoggedIn(),
        'is_check_create_account': isCheckAccount.toString(),
        'password': password,
        ...EmailWithThePayment.fields,
        ...marketingConsent,
        // The order is made when the money arrives, so what was accepted has to start with the payment.
        if (acceptedDocuments != null && acceptedDocuments.isNotEmpty)
          'accepted_documents': acceptedDocuments,
        if (paymentSeen != null) 'payment_seen': paymentSeen,
        if (paymentPlan != null) 'payment_plan': paymentPlan,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      final error = e as DioException;
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e),
          responseValue: (error.response));
    }
  }

  @override
  Future<ApiResponseModel> waysToPay(
          {String? addressId, String? couponCode, String? orderId, bool isForTheWallet = false}) =>
      _askAboutPaying(AppConstants.paymentOptions, <String, dynamic>{
        'for': isForTheWallet
            ? 'wallet'
            : orderId == null
                ? 'basket'
                : 'order',
        if (orderId != null) 'order_id': orderId,
        if ((addressId ?? '').isNotEmpty) 'address_id': addressId,
        if ((couponCode ?? '').isNotEmpty) 'coupon_code': couponCode,
        'current_currency_code': PriceConverter.currencyCodeToSend(Get.context!),
      });

  /// Sent and not read, because the shop keeps what the carrier answered. Empty wherever the customer does not choose.
  @override
  Future<ApiResponseModel> waysOfDelivery(String addressId) =>
      _sayOfDelivery(AppConstants.waysOfDelivery, <String, dynamic>{'address_id': addressId});

  @override
  Future<ApiResponseModel> chooseWayOfDelivery(String addressId,
          {required String cartGroupId, required int wayId, String? time}) =>
      _sayOfDelivery(AppConstants.chooseWayOfDelivery, <String, dynamic>{
        'address_id': addressId,
        'cart_group_id': cartGroupId,
        'way_id': wayId,
        if (time != null) 'time': time,
      });

  Future<ApiResponseModel> _sayOfDelivery(String uri, Map<String, dynamic> about) async {
    try {
      return ApiResponseModel.withSuccess(await dioClient!.post(uri, data: <String, dynamic>{
        ...about,
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false).getGuestToken(),
      }));
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e), responseValue: e is DioException ? e.response : null);
    }
  }

  /// Sent and not read, because the shop refreshes the basket on the way. What is in it is no part of the address.
  @override
  Future<ApiResponseModel> plansOf(String way,
      {String? paymentSeen, String? addressId, String? couponCode}) async {
    try {
      return ApiResponseModel.withSuccess(await dioClient!
          .post(AppConstants.plansToPayBy, data: <String, dynamic>{
        'payment_method': way,
        if (paymentSeen != null) 'payment_seen': paymentSeen,
        if ((addressId ?? '').isNotEmpty) 'address_id': addressId,
        if ((couponCode ?? '').isNotEmpty) 'coupon_code': couponCode,
        'current_currency_code': PriceConverter.currencyCodeToSend(Get.context!),
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
            .getGuestToken(),
      }));
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> stateOfPayment(String paymentId) => _askAboutPaying(
      '${AppConstants.paymentOptions}/payment/$paymentId',
      const <String, dynamic>{});

  /// Never out of the cache: what may be paid and what has been paid are of this moment.
  Future<ApiResponseModel> _askAboutPaying(
      String uri, Map<String, dynamic> about) async {
    try {
      return ApiResponseModel.withSuccess(
          await dioClient!.get(uri, queryParameters: <String, dynamic>{
        ...about,
        'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
            .getGuestToken(),
      }));
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e),
          responseValue: e is DioException ? e.response : null);
    }
  }

  @override
  Future<ApiResponseModel> getReferralAmount(String? amount) async {
    try {
      final response = await dioClient!.post(AppConstants.referralAmountUri,
          data: {
            'coupon_discount': amount,
            'guest_id': Provider.of<AuthController>(Get.context!, listen: false)
                .getGuestToken(),
          });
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
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}