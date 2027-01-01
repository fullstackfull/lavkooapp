import 'package:syriapharmacy/features/checkout/domain/repositories/checkout_repository_interface.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';

class CheckoutService implements CheckoutServiceInterface {
  CheckoutRepositoryInterface checkoutRepositoryInterface;

  CheckoutService({required this.checkoutRepositoryInterface});

  @override
  Future cashOnDeliveryPlaceOrder({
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
    return await checkoutRepositoryInterface.cashOnDeliveryPlaceOrder(
      addressID: addressID,
      couponCode: couponCode,
      couponDiscountAmount: couponDiscountAmount,
      billingAddressId: billingAddressId,
      orderNote: orderNote,
      isCheckCreateAccount: isCheckCreateAccount,
      password: password,
      cashChangeAmount: cashChangeAmount,
      acceptedDocuments: acceptedDocuments,
      marketingConsent: marketingConsent,
      currentCurrencyCode: currentCurrencyCode,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future digitalPaymentPlaceOrder(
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
    return await checkoutRepositoryInterface.digitalPaymentPlaceOrder(
        orderNote,
        customerId,
        addressId,
        billingAddressId,
        couponCode,
        couponDiscount,
        paymentMethod,
        isCheckCreateAccount,
        password,
        acceptedDocuments: acceptedDocuments,
        marketingConsent: marketingConsent,
        paymentSeen: paymentSeen,
        paymentPlan: paymentPlan);
  }

  @override
  Future waysToPay({String? addressId, String? couponCode, String? orderId, bool isForTheWallet = false}) =>
      checkoutRepositoryInterface.waysToPay(
          addressId: addressId, couponCode: couponCode, orderId: orderId, isForTheWallet: isForTheWallet);

  @override
  Future waysOfDelivery(String addressId) => checkoutRepositoryInterface.waysOfDelivery(addressId);

  @override
  Future chooseWayOfDelivery(String addressId, {required String cartGroupId, required int wayId, String? time}) =>
      checkoutRepositoryInterface.chooseWayOfDelivery(addressId, cartGroupId: cartGroupId, wayId: wayId, time: time);

  @override
  Future plansOf(String way, {String? paymentSeen, String? addressId, String? couponCode}) =>
      checkoutRepositoryInterface.plansOf(way,
          paymentSeen: paymentSeen, addressId: addressId, couponCode: couponCode);

  @override
  Future stateOfPayment(String paymentId) =>
      checkoutRepositoryInterface.stateOfPayment(paymentId);

  @override
  Future offlinePaymentList() async {
    return await checkoutRepositoryInterface.offlinePaymentList();
  }

  @override
  Future customsDuty(String? addressId) {
    return checkoutRepositoryInterface.customsDuty(addressId);
  }

  @override
  Future offlinePaymentPlaceOrder(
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
    return await checkoutRepositoryInterface.offlinePaymentPlaceOrder(
        addressID,
        couponCode,
        couponDiscountAmount,
        billingAddressId,
        orderNote,
        typeKey,
        typeValue,
        id,
        name,
        paymentNote,
        isCheckCreateAccount,
        password,
        idempotencyKey,
        acceptedDocuments: acceptedDocuments,
        marketingConsent: marketingConsent);
  }

  @override
  Future walletPaymentPlaceOrder(
      String? addressID,
      String? couponCode,
      String? couponDiscountAmount,
      String? billingAddressId,
      String? orderNote,
      bool? isCheckCreateAccount,
      String? password,
      String? idempotencyKey,
      {String? acceptedDocuments}) async {
    return await checkoutRepositoryInterface.walletPaymentPlaceOrder(
        addressID,
        couponCode,
        couponDiscountAmount,
        billingAddressId,
        orderNote,
        isCheckCreateAccount,
        password,
        idempotencyKey,
        acceptedDocuments: acceptedDocuments);
  }

  @override
  Future getReferralAmount(String? amount) async {
    return await checkoutRepositoryInterface.getReferralAmount(amount);
  }
}