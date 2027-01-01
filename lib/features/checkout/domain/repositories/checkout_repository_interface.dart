import 'package:syriapharmacy/interface/repo_interface.dart';

abstract class CheckoutRepositoryInterface implements RepositoryInterface {
  Future<dynamic> cashOnDeliveryPlaceOrder({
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
    Map<String, String> marketingConsent,
  });

  /// What the shop quotes for customs duty on this basket (H1-09).
  Future<dynamic> customsDuty(String? addressId);

  Future<dynamic> offlinePaymentPlaceOrder(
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
      Map<String, String> marketingConsent});

  Future<dynamic> walletPaymentPlaceOrder(
      String? addressID,
      String? couponCode,
      String? couponDiscountAmount,
      String? billingAddressId,
      String? orderNote,
      bool? isCheckCreateAccount,
      String? password,
      String? idempotencyKey,
      {String? acceptedDocuments});

  Future<dynamic> digitalPaymentPlaceOrder(
      String? orderNote,
      String? customerId,
      String? addressId,
      String? billingAddressId,
      String? couponCode,
      String? couponDiscount,
      String? paymentMethod,
      bool? isCheckCreateAccount,
      String? password,
      {String? acceptedDocuments, Map<String, String> marketingConsent,
      String? paymentSeen,
      String? paymentPlan});

  Future<dynamic> waysToPay({String? addressId, String? couponCode, String? orderId, bool isForTheWallet});

  Future<dynamic> waysOfDelivery(String addressId);

  Future<dynamic> chooseWayOfDelivery(String addressId, {required String cartGroupId, required int wayId, String? time});

  Future<dynamic> plansOf(String way, {String? paymentSeen, String? addressId, String? couponCode});

  Future<dynamic> stateOfPayment(String paymentId);

  Future<dynamic> offlinePaymentList();

  Future<dynamic> getReferralAmount(String? amount);
}