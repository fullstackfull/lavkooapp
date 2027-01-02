import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/checkout/checkout_attempt_key.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:syriapharmacy/features/checkout/domain/models/email_asked.dart';
import 'package:syriapharmacy/features/checkout/domain/models/legal_documents_shown.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/domain/models/placed_order.dart';
import 'package:syriapharmacy/features/checkout/domain/models/plan_to_pay_by.dart';
import 'package:syriapharmacy/features/checkout/controllers/delivery_of_the_parts.dart';
import 'package:syriapharmacy/features/checkout/controllers/plans_of_the_way.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/shipping/customs_duty.dart';
import 'package:syriapharmacy/features/shipping/order_tax.dart';
import 'package:syriapharmacy/features/shipping/shipping_refusal.dart';
import 'package:syriapharmacy/features/storefront/storefront_refusal.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/animated_custom_dialog_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_place_dialog_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

/// An address as it was chosen: its place in the list of that moment, and the address where the list was there.
class _ChosenAddress {
  const _ChosenAddress(this.place, this.address);

  final int place;
  final AddressModel? address;
}

class CheckoutController with ChangeNotifier {
  final CheckoutServiceInterface checkoutServiceInterface;

  CheckoutController({
    required this.checkoutServiceInterface,
  });

  // ============================================================
  // ADDRESS
  // ============================================================

  /// Where the order goes, by the address itself: the list it was chosen from may be asked for again while the page is open.
  _ChosenAddress? _delivery;

  // Billing will ALWAYS use the same address as Delivery
  _ChosenAddress? _bill;

  /// The places of the two in the list as it is now. Null where none is chosen, or where the list has the chosen one no more.
  int? get billingAddressIndex => _placeOf(_bill);

  int? _shippingIndex;

  // ============================================================
  // GENERAL STATES
  // ============================================================

  bool _isLoading = false;
  bool _isCheckCreateAccount = false;
  bool _newUser = false;

  /// The marketing channels ticked beside the account this checkout opens. Nothing is ticked for the customer.
  Set<String> _marketingChoice = const <String>{};

  /// The answer that left with a payment. Its account is opened when the payment is settled, which is after this screen has let go of it.
  Map<String, String> _answerAwaitingItsAccount = const <String, String>{};

  /// Whether the payment that was started last was asked to open an account.
  bool _hasAskedForAnAccount = false;
  bool get hasAskedForAnAccount => _hasAskedForAnAccount;

  /// One key for one checkout attempt, kept across retries of that attempt.
  ///
  /// The server commits the order and then talks to the courier in the same request — up to 30
  /// seconds per vendor — while the app gives up at 60. So a timeout here is routinely a placed
  /// order, and the tap that follows it used to create a second one: two stock decrements, two
  /// deliveries, two COD collections, discovered only when both arrived.
  ///
  /// The key is minted when an attempt begins and deliberately NOT replaced while that attempt is
  /// unresolved, so a retry carries the same key and a server that honours it answers with the first
  /// attempt's order instead of creating another. It is cleared once the outcome is known either
  /// way, which is what makes the customer's next, deliberate order a new one.
  final CheckoutAttemptKey _attempt = CheckoutAttemptKey();

  /// The lines that are chosen in the basket, as the app holds it now.
  Map<int, Object?> _linesInTheBasket() => <int, Object?>{
        for (final CartModel line
            in Get.context?.read<CartController?>()?.cartList ??
                const <CartModel>[])
          if (line.isChecked ?? false)
            line.id ?? 0: (line.quantity, line.price, line.discount),
      };

  /// Whether [order] may go out. Where an earlier one is open that asked for something else, the shop is asked for the basket first: with its
  /// lines gone the earlier one was taken, and with them there this is a new order. Under the old key the shop would answer with the earlier
  /// one, whatever this one asks for.
  Future<bool> _mayGoOut(WhatIsOrdered order, {String? couponCode}) async {
    if (!_attempt.isAnotherOrder(order)) return true;
    final WhatIsOrdered earlier = _attempt.tried!;
    if (order.hasLinesOf(earlier)) {
      final CartController? basket = Get.context?.read<CartController?>();
      final ApiResponseModel? answer = await basket?.getCartData(Get.context!,
          reload: false,
          couponCode: (couponCode ?? '').isEmpty ? null : couponCode);
      if (answer?.response?.statusCode != 200) return false;

      final Map<int, Object?> now = _linesInTheBasket();
      if (!now.keys.any(earlier.lines.containsKey)) _endAttempt();
      if (!mapEquals(now, order.lines)) return false;
    }
    _endAttempt();

    return true;
  }

  /// Nothing is known about the order: the customer looks for it before they order again. A guest has no list of orders to look in.
  void _tellThatItIsNotConfirmed(Function callback) {
    final BuildContext context = Get.context!;
    if (context.read<AuthController?>()?.isLoggedIn() ?? true) {
      callback(
        false,
        getTranslated('order_could_not_be_confirmed', context) ??
            'We could not confirm your order. Check My Orders before trying again.',
        '',
        false,
      );
      return;
    }

    showAnimatedDialog(
        context,
        OrderPlaceDialogWidget(
            scene: LavkooScene.hourglass,
            title: getTranslated('the_order_is_not_confirmed', context),
            description: getTranslated(
                'look_for_the_message_about_your_order_before_you_pay_again',
                context),
            way: getTranslated('track_order', context),
            onWay: () =>
                RouterHelper.getGuestTrackOrderRoute(action: RouteAction.push)),
        dismissible: false,
        willFlip: true);
  }

  void _endAttempt() => _attempt.end();

  int _paymentMethodIndex = -1;

  bool _onlyDigital = true;

  bool get onlyDigital => _onlyDigital;

  int? get addressIndex => _placeOf(_delivery);

  int? get shippingIndex => _shippingIndex;

  bool get isLoading => _isLoading;

  int get paymentMethodIndex => _paymentMethodIndex;

  bool get isCheckCreateAccount => _isCheckCreateAccount;

  Set<String> get marketingChoice => _marketingChoice;

  // ============================================================
  // CHANGE AMOUNT
  // ============================================================

  bool _changeAmountShow = false;

  bool get changeAmountShow => _changeAmountShow;

  double? _cashChangesAmount;

  double? get cashChangesAmount => _cashChangesAmount;

  // ============================================================
  // REFERRAL
  // ============================================================

  ReferralAmount? _referralAmount;

  ReferralAmount? get referralAmount => _referralAmount;

  // ============================================================
  // PAYMENT NAME
  // ============================================================

  String selectedPaymentName = '';

  void setSelectedPayment(String payment) {
    selectedPaymentName = payment;
    notifyListeners();
  }

  // ============================================================
  // TERMS
  // ============================================================

  bool _isAcceptTerms = false;

  bool get isAcceptTerms => _isAcceptTerms;

  // ============================================================
  // TEXT CONTROLLERS
  // ============================================================

  final TextEditingController orderNoteController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  List<String> inputValueList = [];

  PlacedOrder _placedOrder = const PlacedOrder();

  /// What was ordered here last. It has numbers once the shop has taken it.
  PlacedOrder get placedOrder => _placedOrder;

  void keepWhatIsOrdered(PlacedOrder order) => _placedOrder = order;

  void orderIsTaken(List<int> numbers, {bool hasOpenedAccount = false}) =>
      _placedOrder =
          _placedOrder.takenAs(numbers, hasOpenedAccount: hasOpenedAccount);

  // ============================================================
  // PLACE ORDER
  // ============================================================

  CustomsDuty? _customsDuty;

  /// What the shop quotes for customs duty on this basket (H1-09). Null when there is nothing to say, which is every basket that crosses
  /// no border, and then the screen draws no line: a line about duty on an order that never approaches a border is noise.
  CustomsDuty? get customsDuty => _customsDuty;

  OrderTax? _orderTax;

  /// The tax that is in the total of a basket that crosses a border, by its name (H-189). Null for every other basket.
  OrderTax? get orderTax => _orderTax;

  /// Asks the shop what the duty on this basket comes to, for the address the customer is checking out with.
  ///
  /// A failure leaves it null and says nothing. The refusal that stops an order on a route nobody can quote is the server's to make at
  /// placement -- it already makes it -- so a quote that could not be fetched must not become a second, softer refusal here.
  Future<void> getCustomsDuty(String? addressId) async {
    final ApiResponseModel apiResponse =
        await checkoutServiceInterface.customsDuty(addressId);

    _customsDuty = apiResponse.response?.statusCode == 200
        ? CustomsDuty.fromBody(apiResponse.response?.data)
        : null;
    _orderTax = apiResponse.response?.statusCode == 200
        ? OrderTax.fromBody(apiResponse.response?.data)
        : null;

    notifyListeners();
  }

  Future<void> placeOrder({
    required Function callback,
    String? addressID,
    String? couponCode,
    String? couponAmount,
    String? billingAddressId,
    String? orderNote,
    String? transactionId,
    String? paymentNote,
    int? id,
    String? name,
    bool isfOffline = false,
    bool wallet = false,
  }) async {
    // A storefront that may not sell yet never reaches the server: the refusal is shown from here, before the attempt starts. The
    // callback gets it as it gets any failure that is not a confirmed order.
    if (!StorefrontController.maySellIn(Get.context)) {
      callback(
        false,
        getTranslated('storefront_browse_only_notice', Get.context!) ?? '',
        '',
        false,
      );
      return;
    }

    // ============================================================
    // IMPORTANT:
    // Billing Address must always be the same as Delivery Address.
    //
    // If addressID exists, use it as billingAddressId.
    // ============================================================

    if (addressID != null && addressID.isNotEmpty) {
      billingAddressId = addressID;
    }

    // As they are written now: what an earlier try sent is not sent again after it was put right.
    inputValueList = <String>[
      for (final TextEditingController written in inputFieldControllerList)
        written.text.trim(),
    ];

    _isLoading = true;
    _newUser = false;

    final WhatIsOrdered order = WhatIsOrdered(
      lines: _linesInTheBasket(),
      terms: <Object?>[
        isfOffline ? 'offline' : (wallet ? 'wallet' : 'cash'),
        addressID,
        billingAddressId,
        couponCode,
        couponAmount,
        orderNote,
        if (isfOffline) ...<Object?>[
          offlineMethodSelectedId,
          paymentNote,
          ...inputValueList,
        ],
      ],
    );
    notifyListeners();
    if (!await _mayGoOut(order, couponCode: couponCode)) {
      _isLoading = false;
      _tellThatItIsNotConfirmed(callback);
      notifyListeners();
      return;
    }
    final String attemptKey = _attempt.begin(order);
    final Map<String, String> marketingAnswer = _marketingAnswer();
    _answerAwaitingItsAccount = const <String, String>{};

    final String? acceptedDocuments = _acceptedDocuments();

    notifyListeners();

    ApiResponseModel apiResponse;

    // ============================================================
    // OFFLINE PAYMENT
    // ============================================================

    isfOffline
        ? apiResponse = await checkoutServiceInterface.offlinePaymentPlaceOrder(
            addressID,
            couponCode,
            couponAmount,
            billingAddressId,
            orderNote,
            keyList,
            inputValueList,
            offlineMethodSelectedId,
            offlineMethodSelectedName,
            paymentNote,
            _isCheckCreateAccount,
            passwordController.text.trim(),
            attemptKey,
            acceptedDocuments: acceptedDocuments,
            marketingConsent: marketingAnswer,
          )

        // ========================================================
        // WALLET PAYMENT
        // ========================================================

        : wallet
            ? apiResponse =
                await checkoutServiceInterface.walletPaymentPlaceOrder(
                addressID,
                couponCode,
                couponAmount,
                billingAddressId,
                orderNote,
                _isCheckCreateAccount,
                passwordController.text.trim(),
                attemptKey,
                acceptedDocuments: acceptedDocuments,
              )

            // ====================================================
            // CASH ON DELIVERY
            // ====================================================

            : apiResponse =
                await checkoutServiceInterface.cashOnDeliveryPlaceOrder(
                addressID: addressID,
                couponCode: couponCode,
                couponDiscountAmount: couponAmount,

                // IMPORTANT:
                // Billing = Delivery
                billingAddressId: billingAddressId,

                orderNote: orderNote,
                isCheckCreateAccount: _isCheckCreateAccount,
                password: passwordController.text.trim(),
                cashChangeAmount: _cashChangesAmount,
                currentCurrencyCode:
                    PriceConverter.currencyCodeToSend(Get.context!),
                idempotencyKey: attemptKey,
                acceptedDocuments: acceptedDocuments,
                marketingConsent: marketingAnswer,
              );

    // ============================================================
    // ORDER SUCCESS
    // ============================================================

    // An HTTP 200 is not proof that an order exists.
    //
    // Three of the placement endpoints answer 200 with nothing but a message when they refuse —
    // offline payment returns `{"message":"address_not_found"}` with that status where the COD and
    // wallet paths return 403 for the very same condition. Taking the status alone as success showed
    // the customer a placed-order sheet, navigated them away from their cart and fired the purchase
    // analytics for an order that was never created, with an id of the literal string "null".
    //
    // The order ids are the proof, so they are what is checked. A refusal now goes down the same path
    // as any other failure, where the server's own message reaches the customer.
    final String? placedOrderIds = _placedOrderIds(apiResponse);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        placedOrderIds != null) {
      _isCheckCreateAccount = false;
      _marketingChoice = const <String>{};

      _isLoading = false;

      // Clear selected addresses after order
      _delivery = null;
      _bill = null;

      // Keep Same As Delivery enabled
      sameAsBilling = true;

      if (!Provider.of<AuthController>(
        Get.context!,
        listen: false,
      ).isLoggedIn()) {
        // true/false from the API, 1/0 from some builds, and absent on a refusal. Assigning that
        // last case to a non-nullable bool threw, which left a guest on a dead checkout screen.
        final dynamic newUser = apiResponse.response!.data['new_user'];

        _newUser = newUser == true || newUser == 1 || newUser == '1';

        if (_newUser) {
          await MarketingConsentAnswer.recordTheAnswerOfANewAccount(
              marketingAnswer);
        }
      }

      String message = apiResponse.response!.data.toString();

      // ✅ Meta Tracking: Initiate Checkout event
      // This should be called when user proceeds to checkout/payment
      // For now, we'll add it when order is successfully placed
      // In a real implementation, this should be called when user clicks "Proceed to Checkout"
      MetaTrackingService().logInitiateCheckout(
        value: 0.0, // You might want to calculate the actual total value
        currency: PriceConverter.analyticsCurrencyCode(Get.context),
        numItems: 1, // You might want to calculate the actual number of items
      );

      _endAttempt();

      callback(
        true,
        message,
        placedOrderIds,
        _newUser,
      );
    } else if (apiResponse.unanswered) {
      // No clear answer came back, so nothing is known: the order may well exist. Saying it failed is what
      // invites the second one, so the customer is told we could not confirm it and pointed at their
      // orders. _attemptKey is deliberately kept, so if they do try again it is the same attempt.
      _isLoading = false;

      _tellThatItIsNotConfirmed(callback);
    } else if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      // A refusal dressed as a success. ApiChecker has nothing to work with here, because Dio raises
      // no error for a 200, so the message is read out of the body the server did send.
      _isLoading = false;

      _endAttempt();

      showCustomSnackBarWidget(
        _refusalMessage(apiResponse) ??
            getTranslated('order_could_not_be_placed', Get.context!),
        Get.context!,
        snackBarType: SnackBarType.error,
      );
    } else {
      _isLoading = false;
      _endAttempt();

      ApiChecker.checkApi(apiResponse);
      // What the shop asks for before one pays may have changed since this page was opened.
      unawaited(askHowToPay());
    }

    notifyListeners();
  }

  // ============================================================
  // EXTRACT ID
  // ============================================================

  /// The ids of the orders the server says it created, or null if it created none.
  ///
  /// Absent, empty, `[]` and the literal `"null"` all mean the same thing: no order. `extractId`
  /// cannot tell the last of those from a real id, because it reaches it as the four characters
  /// `null` after `.toString()`.
  String? _placedOrderIds(ApiResponseModel apiResponse) {
    final dynamic body = apiResponse.response?.data;
    if (body is! Map) return null;

    final dynamic ids = body['order_ids'];
    if (ids == null) return null;
    if (ids is List && ids.isEmpty) return null;

    final String? extracted = extractId(ids.toString());
    if (extracted == null || extracted == 'null' || extracted == 'false') {
      return null;
    }

    return extracted;
  }

  /// What the server said when it refused with a 200.
  String? _refusalMessage(ApiResponseModel apiResponse) {
    final dynamic body = apiResponse.response?.data;
    if (body is! Map) return null;

    // A basket refused for where it is going carries every reason, each already in the customer's language.
    final String? shipping = ShippingRefusal.messageOf(body);
    if (shipping != null) return shipping;

    final dynamic errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final dynamic first = errors.first;
      if (first is Map && first['message'] != null) {
        return first['message'].toString();
      }
    }

    final dynamic message = body['message'];
    return message == null ? null : message.toString();
  }

  String? extractId(String idsString) {
    String cleaned = idsString.replaceAll(
      RegExp(r'[\[\]\s]'),
      '',
    );

    return cleaned.isNotEmpty ? cleaned : null;
  }

  String? getFirstOrderId(String idsString) {
    if (idsString.trim().isEmpty) {
      return null;
    }

    List<String> ids = idsString.split(',').map((e) => e.trim()).toList();

    return ids.isNotEmpty ? ids.first : null;
  }

  // ============================================================
  // DELIVERY ADDRESS
  // ============================================================

  void setAddressIndex(int index) {
    // Delivery Address
    _delivery = _ChosenAddress(index, _savedAddressAt(index));

    // Billing Address = Delivery Address
    _bill = _delivery;

    // Always enabled
    sameAsBilling = true;

    notifyListeners();

    // The duty depends on where the order is going, so it is asked when that is chosen rather than when the screen opens -- which is also
    // the only moment at which there is an address to ask about (H1-09).
    _askWhatTheDutyComesTo(index);
    AnalyticsReporter.checkoutAddressChosen();
  }

  /// Asks about the address at [index] of the customer's own list, which is the list the checkout screen reads.
  void _askWhatTheDutyComesTo(int index) {
    getCustomsDuty(_savedAddressAt(index)?.id?.toString());
  }

  List<AddressModel>? get _savedAddresses =>
      Provider.of<AddressController>(Get.context!, listen: false).addressList;

  /// The address the order goes to, and null where none is chosen or the chosen one is not there any more.
  AddressModel? get deliveryAddress => _addressOf(_delivery);

  /// Whether an address was chosen for the order that the list has no more.
  bool get isDeliveryAddressGone =>
      _delivery != null && deliveryAddress == null;

  /// The address the bill is made out to, in the same way.
  AddressModel? get billAddress => _addressOf(_bill ?? _delivery);

  /// As the list has it now. While there is no list, as it was when it was chosen.
  AddressModel? _addressOf(_ChosenAddress? chosen) {
    if (chosen == null) return null;
    final List<AddressModel>? addresses = _savedAddresses;
    if (addresses == null) return chosen.address;

    return chosen.address?.id == null
        ? _savedAddressAt(chosen.place)
        : addresses
            .where((AddressModel one) => one.id == chosen.address!.id)
            .firstOrNull;
  }

  int? _placeOf(_ChosenAddress? chosen) {
    if (chosen?.address?.id == null) return chosen?.place;
    final List<AddressModel>? addresses = _savedAddresses;
    if (addresses == null) return chosen!.place;
    final int place = addresses
        .indexWhere((AddressModel one) => one.id == chosen!.address!.id);

    return place == -1 ? null : place;
  }

  /// The address at [index] of the customer's own list, or null when there is none there.
  AddressModel? _savedAddressAt(int? index) {
    final List<AddressModel>? addresses = _savedAddresses;

    return addresses != null &&
            index != null &&
            index >= 0 &&
            index < addresses.length
        ? addresses[index]
        : null;
  }

  /// Why this order cannot be placed to the address chosen for it, or null when there is no such reason (J-14).
  ///
  /// The sentence is the SERVER's, already in the customer's language, and it is the same sentence the checkout refuses the order with --
  /// so a customer stopped here reads what they would have read at the end. Null while the cross-border engine is off, when the server
  /// answers nothing about any address: this can only stop an order and can never let one through.
  String? get deliveryAddressRefusal {
    final AddressModel? chosen = deliveryAddress;

    return chosen?.eligibility.refuses == true
        ? chosen?.storefrontDeliveryRefusal
        : null;
  }

  // ============================================================
  // BILLING ADDRESS
  // ============================================================

  /// The address the bill is made out to: the one the order goes to, or, where nothing of it is shipped, the one chosen for the bill.
  int? get addressOfTheBill => billingAddressIndex ?? addressIndex;

  /// Asked only of an order that ships nothing: every other order's bill follows its delivery, which [setAddressIndex] sees to.
  void setBillingAddressIndex(int index) {
    _bill = _ChosenAddress(index, _savedAddressAt(index));

    // Always enabled
    sameAsBilling = true;

    notifyListeners();
  }

  // ============================================================
  // PAYMENT RESET
  // ============================================================

  void resetPaymentMethod() {
    _paymentMethodIndex = -1;
    _isChosenByTheCustomer = false;
    _questionsAboutPaying++;
    _config?.waysOfTheBasket = null;
    plansOfTheWay.forget();

    isCODChecked = false;
    isWalletChecked = false;
    isOfflineChecked = false;
  }

  // ============================================================
  // HOW THIS BASKET MAY BE PAID
  // ============================================================

  /// Whether the way that is marked was chosen, and not marked for the customer. What they chose is never changed for another.
  bool _isChosenByTheCustomer = false;

  /// An answer that arrives after a later question was asked says nothing about the basket as it is now.
  int _questionsAboutPaying = 0;

  ConfigModel? get _config =>
      Get.context?.read<SplashController?>()?.configModel;

  PaymentOptions? get waysOfTheBasket => _config?.waysOfTheBasket;

  /// Asks the shop how this basket may be paid, where the market answers that. An answer that does not come leaves what is shown: the start of a
  /// payment asks once more, and refuses what is no longer so.
  Future<void> askHowToPay() async {
    final ConfigModel? config = _config;
    if (config == null || !config.asksForTheWaysToPay) {
      keepWhatWasChosen();
      return;
    }

    final int question = ++_questionsAboutPaying;
    final ApiResponseModel answer = await checkoutServiceInterface.waysToPay(
      addressId: _addressToAskWith,
      couponCode: _couponToAskWith,
    );
    if (question != _questionsAboutPaying) return;

    final dynamic told = answer.response?.data;
    if (answer.response?.statusCode == 200 && told is Map) {
      final PaymentOptions options = PaymentOptions.fromJson(told);
      _config?.waysOfTheBasket = options;
      keepWhatWasChosen();
    }
  }

  String? get _addressToAskWith =>
      (deliveryAddress ?? billAddress)?.id?.toString();

  String? get _couponToAskWith {
    final CouponController? coupon = Get.context?.read<CouponController?>();
    return (coupon?.isApplied ?? false) ? coupon?.couponCode : null;
  }

  /// Who brings each part of the basket, where the shop lets the customer say so.
  late final DeliveryOfTheParts deliveryOfTheParts = DeliveryOfTheParts(
      ask: (String address) async {
        final ApiResponseModel answer = await checkoutServiceInterface.waysOfDelivery(address);
        return answer.response?.statusCode == 200 ? answer.response?.data : null;
      },
      tell: (String address, {required String part, required int way, String? time}) async {
        final ApiResponseModel answer =
            await checkoutServiceInterface.chooseWayOfDelivery(address, cartGroupId: part, wayId: way, time: time);
        return answer.response?.statusCode == 200;
      },
      onAnswer: notifyListeners);

  void askHowItIsBrought({required String basket}) =>
      deliveryOfTheParts.lookAt(deliveryAddress?.id?.toString(), basket: basket);

  /// The plans of the company that is chosen, where the shop has any.
  late final PlansOfTheWay plansOfTheWay = PlansOfTheWay(
      ask: (String way) async {
        final ApiResponseModel answer = await checkoutServiceInterface.plansOf(
            way,
            paymentSeen: waysOfTheBasket?.seen,
            addressId: _addressToAskWith,
            couponCode: _couponToAskWith);
        return answer.response?.statusCode == 200
            ? answer.response?.data
            : null;
      },
      onAnswer: notifyListeners);

  void choosePlan(PlanToPayBy plan) {
    plansOfTheWay.chosen = plan;
    notifyListeners();
  }

  void _lookAtThePlans() => plansOfTheWay.lookAt(
      waysOfTheBasket?.methods
          ?.where((PaymentMethods way) => way.keyName == chosenWay)
          .firstOrNull,
      seen: waysOfTheBasket?.seen);

  /// The choice is kept as a place in a list, and the list may have been read anew: it is looked for by its name, and let go only where the shop
  /// no longer offers it.
  void keepWhatWasChosen() {
    final PaymentOptions? options = waysOfTheBasket;

    if (_paymentMethodIndex != -1) {
      _paymentMethodIndex = _config?.checkoutPaymentMethods.indexWhere(
              (PaymentMethods way) =>
                  way.keyName == selectedDigitalPaymentMethodName) ??
          -1;
    }
    if (options?.methods != null) {
      isCODChecked = isCODChecked && options!.lets(PaymentOptions.cash);
      isWalletChecked = isWalletChecked && options!.lets(PaymentOptions.wallet);
      isOfflineChecked =
          isOfflineChecked && options!.lets(PaymentOptions.transfer);
      if (!_isChosenByTheCustomer || !_hasAWay) _markTheWayOfTheShop(options!);
    }
    _lookAtThePlans();
    notifyListeners();
  }

  bool get _hasAWay =>
      _paymentMethodIndex != -1 ||
      isCODChecked ||
      isWalletChecked ||
      isOfflineChecked;

  void _markTheWayOfTheShop(PaymentOptions options) {
    final String? marked = options.marked;
    if (marked == null) return;

    isCODChecked = marked == PaymentOptions.cash;
    isWalletChecked = marked == PaymentOptions.wallet;
    isOfflineChecked = marked == PaymentOptions.transfer;
    _paymentMethodIndex =
        options.methods!.indexWhere((way) => way.keyName == marked);
    selectedDigitalPaymentMethodName = _paymentMethodIndex == -1 ? '' : marked;
    _isChosenByTheCustomer = false;
  }

  /// What is written where the market asks for an e-mail address. It goes with the payment and is kept nowhere else.
  final TextEditingController emailController = TextEditingController();

  String? _emailFault;

  /// What is wrong with it, by its key.
  String? get emailFault => _emailFault;

  String? _emailToSend;

  /// What goes with the payment that starts next; null where the shop asks for none or has it.
  String? get emailToSend => _emailToSend;

  void forgetTheFaultOfTheEmail() {
    if (_emailFault == null) return;
    _emailFault = null;
    notifyListeners();
  }

  /// Whether paying by [way] may start, as far as the e-mail address goes. Where it may not, the field says why.
  bool hasTheEmailFor(EmailAsked? asked, String? way) {
    final bool isToBeWritten =
        asked != null && asked.known == null && asked.isFor(way);
    final String written = emailController.text.trim();
    _emailFault = isToBeWritten ? EmailAsked.faultOf(written) : null;
    _emailToSend = isToBeWritten && _emailFault == null ? written : null;
    notifyListeners();

    return _emailFault == null;
  }

  /// The way that is chosen for this basket, by its key.
  String? get chosenWay => isCODChecked
      ? PaymentOptions.cash
      : isWalletChecked
          ? PaymentOptions.wallet
          : isOfflineChecked
              ? PaymentOptions.transfer
              : _paymentMethodIndex == -1
                  ? null
                  : selectedDigitalPaymentMethodName;

  /// What money may be added to the wallet with. Null where the market is not asked, or the answer did not come.
  Future<PaymentOptions?> waysOfTheWallet() async {
    if (!(_config?.asksForTheWaysToPay ?? false)) return null;
    final ApiResponseModel answer =
        await checkoutServiceInterface.waysToPay(isForTheWallet: true);
    final dynamic told = answer.response?.data;

    return answer.response?.statusCode == 200 && told is Map
        ? PaymentOptions.fromJson(told)
        : null;
  }

  /// How what is still owed of an order may be paid. Null where the market is not asked, or the answer did not come.
  Future<PaymentOptions?> waysOfAnOrder(String orderId) async {
    if (!(_config?.asksForTheWaysToPay ?? false)) return null;
    final ApiResponseModel answer =
        await checkoutServiceInterface.waysToPay(orderId: orderId);
    final dynamic told = answer.response?.data;

    return answer.response?.statusCode == 200 && told is Map
        ? PaymentOptions.fromJson(told)
        : null;
  }

  /// What became of a payment that was still open. Null where the shop could not be asked.
  Future<String?> stateOfAPayment(String payment) async {
    final ApiResponseModel answer =
        await checkoutServiceInterface.stateOfPayment(payment);
    final dynamic told = answer.response?.data;

    return answer.response?.statusCode == 200 && told is Map
        ? told['state']?.toString()
        : null;
  }

  // ============================================================
  // CLEAR DELIVERY ADDRESS
  // ============================================================

  void shippingAddressNull() {
    _delivery = null;

    // Billing follows Delivery
    _bill = null;

    sameAsBilling = true;

    notifyListeners();
  }

  // ============================================================
  // CLEAR BILLING ADDRESS
  // ============================================================

  void billingAddressNull() {
    // Never allow Billing to be independent.
    _bill = _delivery;

    sameAsBilling = true;

    notifyListeners();
  }

  // ============================================================
  // SELECTED SHIPPING ADDRESS
  // ============================================================

  void setSelectedShippingAddress(int index) {
    _shippingIndex = index;

    notifyListeners();
  }

  // ============================================================
  // SELECTED BILLING ADDRESS
  // ============================================================

  void setSelectedBillingAddress(int index) {
    // Ignore separate billing selection.
    // Billing = Delivery.
    _bill = _delivery;

    sameAsBilling = true;

    notifyListeners();
  }

  // ============================================================
  // PAYMENT CHECKBOXES
  // ============================================================

  bool isOfflineChecked = false;

  bool isCODChecked = false;

  bool isWalletChecked = false;

  /// One way is chosen at a time, and pressing the chosen one again leaves it chosen.
  void setOfflineChecked(
    String type, {
    bool notify = true,
  }) {
    if (type == 'offline') {
      isOfflineChecked = true;

      isCODChecked = false;

      isWalletChecked = false;

      _paymentMethodIndex = -1;

      setOfflinePaymentMethodSelectedIndex(0);
    } else if (type == 'cod') {
      isCODChecked = true;

      isOfflineChecked = false;

      isWalletChecked = false;

      _paymentMethodIndex = -1;
    } else if (type == 'wallet') {
      isWalletChecked = true;

      isOfflineChecked = false;

      isCODChecked = false;

      _paymentMethodIndex = -1;
    }
    _isChosenByTheCustomer = notify;
    _lookAtThePlans();
    AnalyticsReporter.checkoutPaymentChosen();

    if (notify) {
      notifyListeners();
    }
  }

  // ============================================================
  // DIGITAL PAYMENT
  // ============================================================

  String selectedDigitalPaymentMethodName = '';

  void setDigitalPaymentMethodName(
    int index,
    String name,
  ) {
    _paymentMethodIndex = index;

    selectedDigitalPaymentMethodName = name;
    _isChosenByTheCustomer = true;
    AnalyticsReporter.checkoutPaymentChosen();

    isCODChecked = false;

    isWalletChecked = false;

    isOfflineChecked = false;
    _lookAtThePlans();

    notifyListeners();
  }

  // ============================================================
  // DIGITAL ONLY
  // ============================================================

  void digitalOnly(
    bool value, {
    bool isUpdate = false,
  }) {
    _onlyDigital = value;

    if (isUpdate) {
      notifyListeners();
    }
  }

  // ============================================================
  // OFFLINE PAYMENT
  // ============================================================

  OfflinePaymentModel? offlinePaymentModel;

  Future<ApiResponseModel> getOfflinePaymentList() async {
    ApiResponseModel apiResponse =
        await checkoutServiceInterface.offlinePaymentList();

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      offlineMethodSelectedIndex = 0;

      offlinePaymentModel = OfflinePaymentModel.fromJson(
        apiResponse.response?.data,
      );
    } else {
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }

    notifyListeners();

    return apiResponse;
  }

  // ============================================================
  // OFFLINE PAYMENT FIELDS
  // ============================================================

  List<TextEditingController> inputFieldControllerList = [];

  List<String?> keyList = [];

  int offlineMethodSelectedIndex = -1;

  int offlineMethodSelectedId = 0;

  String offlineMethodSelectedName = '';

  // ============================================================
  // SELECT OFFLINE PAYMENT METHOD
  // ============================================================

  void setOfflinePaymentMethodSelectedIndex(
    int index, {
    bool notify = true,
  }) {
    keyList = [];

    inputFieldControllerList = [];

    offlineMethodSelectedIndex = index;

    // The shop may not have answered yet with the accounts it takes a transfer on.
    final OfflineMethods? method =
        offlinePaymentModel?.offlineMethods?.elementAtOrNull(index);
    if (method != null) {
      offlineMethodSelectedId = method.id ?? 0;
      offlineMethodSelectedName = method.methodName ?? '';
    }

    for (final MethodInformations asked
        in method?.methodInformations ?? const <MethodInformations>[]) {
      inputFieldControllerList.add(TextEditingController());
      keyList.add(asked.customerInput);
    }

    if (notify) {
      notifyListeners();
    }
  }

  /// The legal texts this checkout showed, so the server can record what the customer agreed to (GCC-11, J-15), the same for all four ways of
  /// paying. Null unless the terms box is ticked, and the list is the one `CheckoutConditionCheckBox` draws its links from -- so a claim can
  /// never name a document the screen did not show. Null adds no parameter to a request.
  String? _acceptedDocuments() => LegalDocumentsShown.requestField(
        Provider.of<SplashController>(Get.context!, listen: false)
            .defaultBusinessPages,
        accepted: _isAcceptTerms,
      );

  // ============================================================
  // DIGITAL PAYMENT PLACE ORDER
  // ============================================================

  Future<ApiResponseModel> digitalPaymentPlaceOrder({
    String? orderNote,
    String? customerId,
    String? addressId,
    String? billingAddressId,
    String? couponCode,
    String? couponDiscount,
    String? paymentMethod,
  }) async {
    // A storefront that may not sell yet never reaches the server: no payment is started.
    if (!StorefrontController.maySellIn(Get.context)) {
      final String browseOnlyNotice =
          getTranslated('storefront_browse_only_notice', Get.context!) ?? '';

      showCustomSnackBarWidget(
        browseOnlyNotice,
        Get.context!,
        snackBarType: SnackBarType.warning,
      );

      return ApiResponseModel.withError(browseOnlyNotice);
    }

    // ============================================================
    // Billing = Delivery
    // ============================================================

    if (addressId != null && addressId.isNotEmpty) {
      billingAddressId = addressId;
    }

    _isLoading = true;

    notifyListeners();

    final Map<String, String> marketingAnswer = _marketingAnswer();
    _hasAskedForAnAccount = _isCheckCreateAccount;
    _answerAwaitingItsAccount = const <String, String>{};

    ApiResponseModel apiResponse =
        await checkoutServiceInterface.digitalPaymentPlaceOrder(
      orderNote,
      customerId,
      addressId,
      billingAddressId,
      couponCode,
      couponDiscount,
      paymentMethod,
      _isCheckCreateAccount,
      passwordController.text.trim(),
      acceptedDocuments: _acceptedDocuments(),
      marketingConsent: marketingAnswer,
      paymentSeen: waysOfTheBasket?.seen,
      paymentPlan: plansOfTheWay.chosen?.chosenBy,
    );

    final String? storefrontRefusal =
        StorefrontRefusal.messageOf(apiResponse.response?.data);

    if (apiResponse.response != null &&
        apiResponse.response?.statusCode == 200) {
      _answerAwaitingItsAccount = marketingAnswer;

      _delivery = null;

      _bill = null;

      // Keep enabled
      sameAsBilling = true;

      _isLoading = false;

      // ✅ Meta Tracking: Initiate Checkout event for digital payment
      MetaTrackingService().logInitiateCheckout(
        value: 0.0, // You might want to calculate the actual total value
        currency: PriceConverter.analyticsCurrencyCode(Get.context),
        numItems: 1, // You might want to calculate the actual number of items
      );

      // ✅ Meta Tracking: Purchase event will be called after payment completion
      // For digital payments, the purchase event should be called after successful payment redirect

      RouterHelper.getDigitalPaymentScreenRoute(
        url: apiResponse.response?.data['redirect_link'] ?? '',
        fromWallet: false,
        action: RouteAction.pushReplacement,
      );
    } else if (apiResponse.error == 'Already registered ') {
      _isLoading = false;

      showCustomSnackBarWidget(
        getTranslated(
          apiResponse.error,
          Get.context!,
        ),
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
    } else if (storefrontRefusal != null) {
      // The server refused to start a payment in a storefront that may not sell yet. Its message is shown as it is, because it is already
      // in the customer's language, and it is never mistaken for a gateway that is not configured.
      _isLoading = false;

      showCustomSnackBarWidget(
        storefrontRefusal,
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
    } else if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 403) {
      _isLoading = false;

      showCustomSnackBarWidget(
        getTranslated(
          apiResponse.error,
          Get.context!,
        ),
        Get.context!,
        snackBarType: SnackBarType.error,
      );
    } else {
      _isLoading = false;

      showCustomSnackBarWidget(
        getTranslated(
          'payment_method_not_properly_configured',
          Get.context!,
        ),
        Get.context!,
        snackBarType: SnackBarType.error,
      );
    }

    // A plan that was refused is not sent a second time: the plans are asked for anew with the ways.
    if (apiResponse.response?.statusCode == 403) plansOfTheWay.forget();

    // The shop refused what is no longer so and said what there is now: the page shows that, and the customer chooses again.
    if (PaymentOptions.ofARefusal(apiResponse.response?.data)
        case final PaymentOptions now?) {
      _config?.waysOfTheBasket = now;
      keepWhatWasChosen();
    }
    if (apiResponse.response?.statusCode == 403) unawaited(askHowToPay());

    notifyListeners();

    return apiResponse;
  }

  // ============================================================
  // SAME AS DELIVERY
  // ============================================================

  // IMPORTANT:
  // This is ALWAYS true.
  bool sameAsBilling = true;

  void setSameAsBilling({
    bool isUpdate = true,
  }) {
    // Never toggle.
    // Always enabled.
    sameAsBilling = true;

    // Billing = Delivery
    _bill = _delivery;

    if (isUpdate) {
      notifyListeners();
    }
  }

  // ============================================================
  // CLEAR DATA
  // ============================================================

  void clearData() {
    emailController.clear();
    _emailFault = null;
    _emailToSend = null;

    orderNoteController.clear();

    passwordController.clear();

    confirmPasswordController.clear();

    _isCheckCreateAccount = false;

    _marketingChoice = const <String>{};

    _cashChangesAmount = null;
  }

  // ============================================================
  // CREATE ACCOUNT
  // ============================================================

  void setIsCheckCreateAccount(
    bool isCheck, {
    bool update = true,
  }) {
    _isCheckCreateAccount = isCheck;

    if (update) {
      notifyListeners();
    }
  }

  void setMarketingChoice(Set<String> ticked) {
    _marketingChoice = ticked;

    notifyListeners();
  }

  /// The fields to send beside the account to open, and none when no account is asked for or the shop asks nothing.
  Map<String, String> _marketingAnswer() => _isCheckCreateAccount
      ? Provider.of<SplashController>(Get.context!, listen: false)
              .configModel
              ?.marketingConsent
              ?.answer(_marketingChoice) ??
          const <String, String>{}
      : const <String, String>{};

  /// The payment is settled and its account is open, so this device keeps the answer that left with it. An answer is kept once.
  Future<void> recordTheAnswerOfTheAccountThePaymentOpened() async {
    final Map<String, String> answer = _answerAwaitingItsAccount;
    _answerAwaitingItsAccount = const <String, String>{};

    await MarketingConsentAnswer.recordTheAnswerOfANewAccount(answer);
  }

  // ============================================================
  // CHANGE AMOUNT
  // ============================================================

  void toggleChangeAmountShow() {
    _changeAmountShow = !_changeAmountShow;

    notifyListeners();
  }

  void onChangeCashChangesAmount(
    double? amount,
  ) {
    _cashChangesAmount = amount;
  }

  // ============================================================
  // REFERRAL
  // ============================================================

  Future<ApiResponseModel> getReferralAmount(
    String? amount,
  ) async {
    ApiResponseModel apiResponse =
        await checkoutServiceInterface.getReferralAmount(amount);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _referralAmount = ReferralAmount.fromJson(
        apiResponse.response.data,
      );
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();

    return apiResponse;
  }

  // ============================================================
  // TERMS
  // ============================================================

  void toggleTermsCheck({
    bool isUpdate = true,
  }) {
    _isAcceptTerms = !_isAcceptTerms;

    if (isUpdate) {
      notifyListeners();
    }
  }

  // ============================================================
  // PAYMENT SELECTION
  // ============================================================

  void updatePaymentSelection() {
    notifyListeners();
  }
}

// import 'package:syriapharmacy/data/model/api_response.dart';
// import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
// import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
// import 'package:syriapharmacy/features/checkout/domain/services/checkout_service_interface.dart';
// import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
// import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
// import 'package:syriapharmacy/helper/api_checker.dart';
// import 'package:syriapharmacy/helper/route_healper.dart';
// import 'package:syriapharmacy/localization/language_constrants.dart';
// import 'package:syriapharmacy/main.dart';
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
// import 'package:provider/provider.dart';
//
// class CheckoutController with ChangeNotifier {
//   final CheckoutServiceInterface checkoutServiceInterface;
//   CheckoutController({required this.checkoutServiceInterface});
//
//   int? _addressIndex;
//   int? _billingAddressIndex;
//   int? get billingAddressIndex => _billingAddressIndex;
//   int? _shippingIndex;
//   bool _isLoading = false;
//   bool _isCheckCreateAccount = false;
//   bool _newUser = false;
//
//   int _paymentMethodIndex = -1;
//   bool _onlyDigital = true;
//   bool get onlyDigital => _onlyDigital;
//   int? get addressIndex => _addressIndex;
//   int? get shippingIndex => _shippingIndex;
//   bool get isLoading => _isLoading;
//   int get paymentMethodIndex => _paymentMethodIndex;
//   bool get isCheckCreateAccount => _isCheckCreateAccount;
//
//   bool _changeAmountShow = false;
//   bool get changeAmountShow => _changeAmountShow;
//
//   double? _cashChangesAmount;
//   double? get cashChangesAmount => _cashChangesAmount;
//
//   ReferralAmount? _referralAmount;
//   ReferralAmount? get referralAmount => _referralAmount;
//
//   String selectedPaymentName = '';
//   void setSelectedPayment(String payment) {
//     selectedPaymentName = payment;
//     notifyListeners();
//   }
//
//   bool _isAcceptTerms = false;
//   bool get isAcceptTerms => _isAcceptTerms;
//
//   final TextEditingController orderNoteController = TextEditingController();
//   final TextEditingController passwordController = TextEditingController();
//   final TextEditingController confirmPasswordController =
//       TextEditingController();
//   List<String> inputValueList = [];
//
//   Future<void> placeOrder(
//       {required Function callback,
//       String? addressID,
//       String? couponCode,
//       String? couponAmount,
//       String? billingAddressId,
//       String? orderNote,
//       String? transactionId,
//       String? paymentNote,
//       int? id,
//       String? name,
//       bool isfOffline = false,
//       bool wallet = false}) async {
//     for (TextEditingController textEditingController
//         in inputFieldControllerList) {
//       inputValueList.add(textEditingController.text.trim());
//     }
//
//     _isLoading = true;
//     _newUser = false;
//     notifyListeners();
//     ApiResponseModel apiResponse;
//     isfOffline
//         ? apiResponse = await checkoutServiceInterface.offlinePaymentPlaceOrder(
//             addressID,
//             couponCode,
//             couponAmount,
//             billingAddressId,
//             orderNote,
//             keyList,
//             inputValueList,
//             offlineMethodSelectedId,
//             offlineMethodSelectedName,
//             paymentNote,
//             _isCheckCreateAccount,
//             passwordController.text.trim())
//         : wallet
//             ? apiResponse =
//                 await checkoutServiceInterface.walletPaymentPlaceOrder(
//                     addressID,
//                     couponCode,
//                     couponAmount,
//                     billingAddressId,
//                     orderNote,
//                     _isCheckCreateAccount,
//                     passwordController.text.trim())
//             : apiResponse =
//                 await checkoutServiceInterface.cashOnDeliveryPlaceOrder(
//                 addressID: addressID,
//                 couponCode: couponCode,
//                 couponDiscountAmount: couponAmount,
//                 billingAddressId: billingAddressId,
//                 orderNote: orderNote,
//                 isCheckCreateAccount: _isCheckCreateAccount,
//                 password: passwordController.text.trim(),
//                 cashChangeAmount: _cashChangesAmount,
//                 currentCurrencyCode:
//                     Provider.of<SplashController>(Get.context!, listen: false)
//                         .myCurrency
//                         ?.code,
//               );
//
//     if (apiResponse.response != null &&
//         apiResponse.response!.statusCode == 200) {
//       _isCheckCreateAccount = false;
//       _isLoading = false;
//       _addressIndex = null;
//       _billingAddressIndex = null;
//       sameAsBilling = false;
//       if (!Provider.of<AuthController>(Get.context!, listen: false)
//           .isLoggedIn()) {
//         _newUser = apiResponse.response!.data['new_user'];
//       }
//
//       String message = apiResponse.response!.data.toString();
//       callback(
//           true,
//           message,
//           extractId(apiResponse.response!.data['order_ids'].toString()),
//           _newUser);
//     } else {
//       _isLoading = false;
//       ApiChecker.checkApi(apiResponse);
//     }
//     notifyListeners();
//   }
//
//   String? extractId(String idsString) {
//     String cleaned = idsString.replaceAll(RegExp(r'[\[\]\s]'), '');
//     return cleaned.isNotEmpty ? cleaned : null;
//   }
//
//   String? getFirstOrderId(String idsString) {
//     if (idsString.trim().isEmpty) return null;
//
//     List<String> ids = idsString.split(',').map((e) => e.trim()).toList();
//
//     return ids.isNotEmpty ? ids.first : null;
//   }
//
//   void setAddressIndex(int index) {
//     _addressIndex = index;
//     notifyListeners();
//   }
//
//   void setBillingAddressIndex(int index) {
//     _billingAddressIndex = index;
//     notifyListeners();
//   }
//
//   void resetPaymentMethod() {
//     _paymentMethodIndex = -1;
//     isCODChecked = false;
//     isWalletChecked = false;
//     isOfflineChecked = false;
//   }
//
//   void shippingAddressNull() {
//     _addressIndex = null;
//     notifyListeners();
//   }
//
//   void billingAddressNull() {
//     _billingAddressIndex = null;
//     notifyListeners();
//   }
//
//   void setSelectedShippingAddress(int index) {
//     _shippingIndex = index;
//     notifyListeners();
//   }
//
//   void setSelectedBillingAddress(int index) {
//     _billingAddressIndex = index;
//     notifyListeners();
//   }
//
//   bool isOfflineChecked = false;
//   bool isCODChecked = false;
//   bool isWalletChecked = false;
//
//   void setOfflineChecked(String type, {bool notify = true}) {
//     if (type == 'offline') {
//       isOfflineChecked = !isOfflineChecked;
//       isCODChecked = false;
//       isWalletChecked = false;
//       _paymentMethodIndex = -1;
//       setOfflinePaymentMethodSelectedIndex(0);
//     } else if (type == 'cod') {
//       isCODChecked = !isCODChecked;
//       isOfflineChecked = false;
//       isWalletChecked = false;
//       _paymentMethodIndex = -1;
//     } else if (type == 'wallet') {
//       isWalletChecked = !isWalletChecked;
//       isOfflineChecked = false;
//       isCODChecked = false;
//       _paymentMethodIndex = -1;
//     }
//
//     if (notify) {
//       notifyListeners();
//     }
//   }
//
//   String selectedDigitalPaymentMethodName = '';
//
//   void setDigitalPaymentMethodName(int index, String name) {
//     _paymentMethodIndex = index;
//     selectedDigitalPaymentMethodName = name;
//     isCODChecked = false;
//     isWalletChecked = false;
//     isOfflineChecked = false;
//     notifyListeners();
//   }
//
//   void digitalOnly(bool value, {bool isUpdate = false}) {
//     _onlyDigital = value;
//     if (isUpdate) {
//       notifyListeners();
//     }
//   }
//
//   OfflinePaymentModel? offlinePaymentModel;
//   Future<ApiResponseModel> getOfflinePaymentList() async {
//     ApiResponseModel apiResponse =
//         await checkoutServiceInterface.offlinePaymentList();
//     if (apiResponse.response != null &&
//         apiResponse.response!.statusCode == 200) {
//       offlineMethodSelectedIndex = 0;
//       offlinePaymentModel =
//           OfflinePaymentModel.fromJson(apiResponse.response?.data);
//     } else {
//       ApiChecker.checkApi(apiResponse);
//     }
//     notifyListeners();
//     return apiResponse;
//   }
//
//   List<TextEditingController> inputFieldControllerList = [];
//   List<String?> keyList = [];
//   int offlineMethodSelectedIndex = -1;
//   int offlineMethodSelectedId = 0;
//   String offlineMethodSelectedName = '';
//
//   void setOfflinePaymentMethodSelectedIndex(int index, {bool notify = true}) {
//     keyList = [];
//     inputFieldControllerList = [];
//     offlineMethodSelectedIndex = index;
//     if (offlinePaymentModel != null &&
//         offlinePaymentModel!.offlineMethods != null &&
//         offlinePaymentModel!.offlineMethods!.isNotEmpty) {
//       offlineMethodSelectedId =
//           offlinePaymentModel!.offlineMethods![offlineMethodSelectedIndex].id!;
//       offlineMethodSelectedName = offlinePaymentModel!
//           .offlineMethods![offlineMethodSelectedIndex].methodName!;
//     }
//
//     if (offlinePaymentModel!.offlineMethods != null &&
//         offlinePaymentModel!.offlineMethods!.isNotEmpty &&
//         offlinePaymentModel!
//             .offlineMethods![index].methodInformations!.isNotEmpty) {
//       for (int i = 0;
//           i <
//               offlinePaymentModel!
//                   .offlineMethods![index].methodInformations!.length;
//           i++) {
//         inputFieldControllerList.add(TextEditingController());
//         keyList.add(offlinePaymentModel!
//             .offlineMethods![index].methodInformations![i].customerInput);
//       }
//     }
//     if (notify) {
//       notifyListeners();
//     }
//   }
//
//   Future<ApiResponseModel> digitalPaymentPlaceOrder(
//       {String? orderNote,
//       String? customerId,
//       String? addressId,
//       String? billingAddressId,
//       String? couponCode,
//       String? couponDiscount,
//       String? paymentMethod}) async {
//     _isLoading = true;
//     notifyListeners();
//
//     ApiResponseModel apiResponse =
//         await checkoutServiceInterface.digitalPaymentPlaceOrder(
//             orderNote,
//             customerId,
//             addressId,
//             billingAddressId,
//             couponCode,
//             couponDiscount,
//             paymentMethod,
//             _isCheckCreateAccount,
//             passwordController.text.trim());
//
//     if (apiResponse.response != null &&
//         apiResponse.response?.statusCode == 200) {
//       _addressIndex = null;
//       _billingAddressIndex = null;
//       sameAsBilling = false;
//       _isLoading = false;
//
//       RouterHelper.getDigitalPaymentScreenRoute(
//         url: apiResponse.response?.data['redirect_link'] ?? '',
//         fromWallet: false,
//         action: RouteAction.pushReplacement,
//       );
//     } else if (apiResponse.error == 'Already registered ') {
//       _isLoading = false;
//       showCustomSnackBarWidget(
//           getTranslated(apiResponse.error, Get.context!), Get.context!,
//           snackBarType: SnackBarType.warning);
//     } else if (apiResponse.response != null &&
//         apiResponse.response!.statusCode == 403) {
//       _isLoading = false;
//       showCustomSnackBarWidget(
//           getTranslated(apiResponse.error, Get.context!), Get.context!,
//           snackBarType: SnackBarType.error);
//     } else {
//       _isLoading = false;
//       showCustomSnackBarWidget(
//           getTranslated('payment_method_not_properly_configured', Get.context!),
//           Get.context!,
//           snackBarType: SnackBarType.error);
//     }
//     notifyListeners();
//     return apiResponse;
//   }
//
//   bool sameAsBilling = false;
//   void setSameAsBilling({bool isUpdate = true}) {
//     sameAsBilling = !sameAsBilling;
//     if (isUpdate) {
//       notifyListeners();
//     }
//   }
//
//   void clearData() {
//     orderNoteController.clear();
//     passwordController.clear();
//     confirmPasswordController.clear();
//     _isCheckCreateAccount = false;
//     _cashChangesAmount = null;
//   }
//
//   void setIsCheckCreateAccount(bool isCheck, {bool update = true}) {
//     _isCheckCreateAccount = isCheck;
//     if (update) {
//       notifyListeners();
//     }
//   }
//
//   void toggleChangeAmountShow() {
//     _changeAmountShow = !_changeAmountShow;
//     notifyListeners();
//   }
//
//   void onChangeCashChangesAmount(double? amount) => _cashChangesAmount = amount;
//
//   Future<ApiResponseModel> getReferralAmount(String? amount) async {
//     ApiResponseModel apiResponse =
//         await checkoutServiceInterface.getReferralAmount(amount);
//     if (apiResponse.response != null &&
//         apiResponse.response!.statusCode == 200) {
//       _referralAmount = ReferralAmount.fromJson(apiResponse.response.data);
//     } else {
//       ApiChecker.checkApi(apiResponse);
//     }
//     notifyListeners();
//     return apiResponse;
//   }
//
//   void toggleTermsCheck({bool isUpdate = true}) {
//     _isAcceptTerms = !_isAcceptTerms;
//     if (isUpdate) {
//       notifyListeners();
//     }
//   }
//
//   void updatePaymentSelection() {
//     notifyListeners();
//   }
// }
