import 'dart:math' as math;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/domain/services/cart_service_interface.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

class CartController extends ChangeNotifier with StorefrontChangeAware {
  final CartServiceInterface? cartServiceInterface;
  CartController({
    required this.cartServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  List<CartModel> _cartList = [];
  List<bool> isSelectedList = [];
  double amount = 0.0;
  bool isSelectAll = true;
  bool _cartLoading = false;
  bool get cartLoading => _cartLoading;
  CartModel? cart;
  String? _updateQuantityErrorText;
  String? get addOrderStatusErrorText => _updateQuantityErrorText;
  bool _getData = true;
  bool _addToCartLoading = false;
  bool get addToCartLoading => _addToCartLoading;
  List<CartModel> get cartList => _cartList;
  Set<String?> get _shops => {for (final line in _cartList) line.cartGroupId};
  bool get getData => _getData;

  /// How far the basket has come towards being sent for nothing, from nothing to all of it: as far
  /// as the shop in it that has come least. Null where none of its shops offers it.
  double? get wayToFreeDelivery {
    final reached = [
      for (final line in _cartList)
        if (line.freeDeliveryOrderAmount case final offer?
            when offer.status == 1)
          (offer.percentage ?? 0) / 100,
    ];
    return reached.isEmpty
        ? null
        : reached.reduce(math.min).clamp(0.0, 1.0).toDouble();
  }

  final Set<int> _beingChosen = {};
  final Set<int?> _beingTakenOut = {};

  /// Whether the shop is being asked to take the line of this [id] along with the order, or to leave it out.
  bool isBeingChosen(int? id) => _beingChosen.contains(id);

  /// Whether the line of this [id] is on its way out of the basket.
  bool isBeingTakenOut(int? id) => _beingTakenOut.contains(id);

  /// Whether a change is on its way to the shop, so that the sums still tell of the basket before it.
  bool get isAsking =>
      _beingChosen.isNotEmpty ||
      _cartList.any(
          (line) => (line.increment ?? false) || (line.decrement ?? false));

  /// How the basket is sent has to be asked for: the page of it was opened, or other shops are in it than before.
  void setCartData() {
    _getData = true;
  }

  void getCartDataLoaded() {
    _getData = false;
  }

  Future<ApiResponseModel> getCartData(BuildContext context,
          {bool reload = true, String? couponCode}) =>
      _loadCart(reload: reload, couponCode: couponCode);

  Future<ApiResponseModel> _loadCart(
      {bool reload = true, String? couponCode}) async {
    final String? storefront = StorefrontScope.current;
    if (reload) {
      _cartLoading = true;
    }
    ApiResponseModel apiResponse =
        await cartServiceInterface!.getCartList(couponCode: couponCode);

    // The cart is kept per storefront: the answer of the storefront the customer has left is never shown as the cart of the one they are
    // on.
    if (!StorefrontScope.isCurrent(storefront)) return apiResponse;

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final shopsBefore = _shops;
      _cartList = [];
      apiResponse.response!.data
          .forEach((cart) => _cartList.add(CartModel.fromJson(cart)));
      if (!setEquals(shopsBefore, _shops)) setCartData();
      _cartLoading = false;
    } else {
      _cartLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    _cartLoading = false;
    notifyListeners();
    return apiResponse;
  }

  void setIsCartLoading() {
    _cartLoading = true;
  }

  bool updatingIncrement = false;
  bool updatingDecrement = false;

  /// The row this call is about, found by its own id.
  ///
  /// Every write below happens AFTER a network await, and [getCartData] replaces
  /// the whole list — so the position a caller passed may by then belong to a
  /// different product or to nothing at all. Two carts mutating at once (a grid
  /// of cards makes that ordinary) used to throw a RangeError here and abandon
  /// the second update half-done. The index is still accepted, as a hint.
  CartModel? _row(int? key, int index) {
    final int found = cartList.indexWhere((row) => row.id == key);
    if (found != -1) return cartList[found];
    if (key == null && index >= 0 && index < cartList.length) {
      return cartList[index];
    }
    return null;
  }

  /// The basket after a change to it. A coupon that was put in takes something else off it now, so the shop is asked for both.
  Future<void> readAgain() async {
    final coupon = Get.context?.read<CouponController?>();
    if (coupon?.isApplied ?? false) {
      await coupon!.askAgain();
    } else {
      await _loadCart(reload: false);
    }
  }

  Future<ApiResponseModel> updateCartProductQuantity(int? key, int quantity,
      BuildContext context, bool increment, int index) async {
    CartModel? row = _row(key, index);
    if (increment) {
      row?.increment = true;
    } else {
      row?.decrement = true;
    }
    notifyListeners();
    ApiResponseModel apiResponse;
    apiResponse = await cartServiceInterface!.updateQuantity(key, quantity);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final Object? answer = apiResponse.response!.data;
      // The shop refuses inside a 200, with the quantity left as it was. That it did as it was asked is seen on the line itself.
      if (answer is Map && answer['status'] == 0) {
        showCustomSnackBarWidget('${answer['message']}', Get.context!,
            snackBarType: SnackBarType.warning);
      }
      await readAgain();
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    row = _row(key, index);
    row?.increment = false;
    row?.decrement = false;
    notifyListeners();
    return apiResponse;
  }

  /// Whoever asks quietly says itself what came of it, and nothing is closed for it.
  Future<ApiResponseModel> addToCartAPI(
      CartModelBody cart,
      BuildContext context,
      List<ChoiceOptions> choices,
      List<int>? variationIndexes,
      {int buyNow = 0,
      int? shippingMethodExist,
      int? shippingMethodId,
      bool isQuiet = false}) async {
    _addToCartLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse = await cartServiceInterface!
        .addToCartListData(cart, choices, variationIndexes, buyNow,
            shippingMethodExist, shippingMethodId);
    _addToCartLoading = false;
    if (apiResponse.isDone) {
      if (!isQuiet) {
        Navigator.of(Get.context!).pop();
        showCustomSnackBarWidget(
            apiResponse.response!.data['message'], Get.context!,
            snackBarType: SnackBarType.success);
      }
      getCartData(Get.context!);
      // ✅ Meta Tracking: Add to Cart event
      MetaTrackingService().logAddToCart(
        productId: cart.productId.toString(),
        productName: cart.variant ?? 'Product',
        price: cart.digitalVariantPrice ?? 0.0,
        currency: PriceConverter.analyticsCurrencyCode(Get.context),
      );
    } else if (apiResponse.refusal case final refusal?) {
      if (!isQuiet) {
        showCustomSnackBarWidget(refusal, Get.context!,
            snackBarType: SnackBarType.error);
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> restockRequest(
      CartModelBody cart,
      BuildContext context,
      List<ChoiceOptions> choices,
      List<int>? variationIndexes,
      {int buyNow = 0,
      int? shippingMethodExist,
      int? shippingMethodId,
      String? variationType,
      bool isQuiet = false}) async {
    _addToCartLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse = await cartServiceInterface!.restockRequest(
        cart,
        choices,
        variationIndexes,
        buyNow,
        shippingMethodExist,
        shippingMethodId);

    _addToCartLoading = false;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (!isQuiet) Navigator.of(Get.context!).pop();
      if (context.mounted) {
        Provider.of<ProductDetailsController>(context, listen: false)
            .updateProductRestock(
                variantKey: variationType, productId: cart.productId);
      }
      await FirebaseMessaging.instance
          .subscribeToTopic(apiResponse.response!.data['topic']);
      if (!isQuiet) {
        showCustomSnackBarWidget(
            apiResponse.response!.data['message'], Get.context!,
            snackBarType:
                apiResponse.isDone ? SnackBarType.success : SnackBarType.error);
      }
    } else {
      _addToCartLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<void> removeFromCartAPI(int? key, int index) async {
    if (!_beingTakenOut.add(key)) return;
    _row(key, index)?.decrement = true;
    notifyListeners();
    ApiResponseModel apiResponse = await cartServiceInterface!.delete(key!);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      await readAgain();
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _beingTakenOut.remove(key);
    cartList.where((row) => row.id == key).firstOrNull?.decrement = false;
    notifyListeners();
  }

  Future<void> addRemoveCartSelectedItem(List<int> ids, bool action) async {
    _beingChosen.addAll(ids);
    notifyListeners();
    Map<String, dynamic> data = {
      'ids': ids,
      'action': action ? 'checked' : 'unchecked'
    };
    ApiResponseModel apiResponse =
        await cartServiceInterface!.addRemoveCartSelectedItem(data);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      await Future.wait([
        Provider.of<ShippingController>(Get.context!, listen: false)
            .getChosenShippingMethod(Get.context!),
        readAgain(),
      ]);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _beingChosen.removeAll(ids);
    notifyListeners();
  }

  /// The customer is on another storefront, which has a cart of its own: nothing of the previous one is shown, not even while the new one
  /// loads, and a guest's cart is asked for as much as a signed-in customer's.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _cartList = [];
    isSelectedList = [];
    amount = 0.0;
    isSelectAll = true;
    cart = null;
    _updateQuantityErrorText = null;
    _beingChosen.clear();
    _beingTakenOut.clear();
    _cartLoading = true;
    notifyListeners();

    await _loadCart();
  }

  void resetCartList({bool isUpdate = true}) {
    _cartList = [];
    if (isUpdate) {
      notifyListeners();
    }
  }

  Future<void> mergeGuestCart() async {
    final AuthController auth =
        Provider.of<AuthController>(Get.context!, listen: false);
    final String? guestCartId = auth.getGuestCartId();
    ApiResponseModel apiResponse = await cartServiceInterface!.mergeGuestCart();
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      await auth.forgetGuestCart(guestCartId);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }
}

/// How the shop answered an order: it can refuse one with a code, and with an answer of its own as
/// well, in which `status` is 0 and `message` says why.
extension AnswerToAnOrder on ApiResponseModel {
  bool get _isAnswered => response?.statusCode == 200;

  bool get _isRefused {
    final answer = response?.data;
    return answer is Map && answer['status'] == 0;
  }

  bool get isDone => _isAnswered && !_isRefused;

  /// Why it was refused, in the shop's own words.
  String? get refusal =>
      _isAnswered && _isRefused ? '${response!.data['message']}' : null;
}
