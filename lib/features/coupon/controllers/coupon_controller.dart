import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_model.dart';
import 'package:syriapharmacy/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class CouponController extends ChangeNotifier with StorefrontChangeAware {
  final CouponServiceInterface? couponRepo;
  CouponController({
    required this.couponRepo,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  CouponModel? _coupon;
  double? _discount;
  bool _isLoading = false;
  CouponModel? get coupon => _coupon;
  double? get discount => _discount;
  bool get isLoading => _isLoading;
  String _couponCode = '';
  String get couponCode => _couponCode;

  /// Whether a coupon takes something off the basket as it is now.
  bool get isApplied => (_discount ?? 0) != 0;

  Future<void> removeCoupon() async {
    removePrevCouponData();
    notifyListeners();
    await _readTheBasket();
    notifyListeners();
  }

  /// Puts a coupon in, and answers why the shop refused it, or null when it did not.
  Future<String?> applyCoupon(
      BuildContext context, String coupon, double order) async {
    _isLoading = true;
    notifyListeners();
    final refusal = await _ask(coupon);
    if (refusal == null) await _readTheBasket();
    _isLoading = false;
    notifyListeners();
    return refusal;
  }

  /// What is in the basket has changed: the shop is asked again what the coupon takes off it, and one that no longer holds is taken out.
  Future<void> askAgain() async {
    final refusal = await _ask(_couponCode);
    if (refusal != null) {
      removePrevCouponData();
      showCustomSnackBarWidget(refusal, Get.context!,
          snackBarType: SnackBarType.warning);
    }
    await _readTheBasket();
    notifyListeners();
  }

  Future<String?> _ask(String coupon) async {
    final String? storefront = StorefrontScope.current;
    final ApiResponseModel answer = await couponRepo!.get(coupon);
    // What the storefront the customer has left takes off is nothing to the basket of the one they are on.
    if (!StorefrontScope.isCurrent(storefront)) return null;

    if (answer.response?.statusCode != 200) {
      return '${answer.response?.data ?? getTranslated('no_internet_connection', Get.context!)}';
    }
    _couponCode = coupon;
    _discount =
        double.tryParse('${answer.response!.data['coupon_discount']}') ?? 0;
    return null;
  }

  /// The basket with the coupon taken off it, and what an invitation takes off the rest.
  Future<void> _readTheBasket() async {
    await Provider.of<CartController>(Get.context!, listen: false).getCartData(
        Get.context!,
        reload: false,
        couponCode: isApplied ? _couponCode : null);
    Provider.of<CheckoutController>(Get.context!, listen: false)
        .getReferralAmount(isApplied
            ? PriceConverter.convertPriceWithoutSymbol(Get.context!, _discount)
            : '0');
  }

  List<Coupons>? couponList;
  CouponItemModel? couponItemModel;

  /// Whether the shop was asked for the customer's coupons and did not give them.
  bool get areCouponsMissing => _areCouponsMissing;
  bool _areCouponsMissing = false;

  Future<void> getCouponList(BuildContext context, int offset) async {
    _areCouponsMissing = false;
    _isLoading = true;
    final ApiResponseModel apiResponse =
        await couponRepo!.getList(offset: offset);
    final bool haveCome = apiResponse.response?.statusCode == 200;
    if (haveCome) {
      final page = CouponItemModel.fromJson(apiResponse.response!.data);
      couponItemModel = page;
      couponList = [...page.coupons!];
    }
    _areCouponsMissing = !haveCome;
    _isLoading = false;
    notifyListeners();
  }

  List<Coupons>? availableCouponList;
  Future<void> getAvailableCouponList() async {
    final String? storefront = StorefrontScope.current;
    final ApiResponseModel apiResponse =
        await couponRepo!.getAvailableCouponList();
    if (!StorefrontScope.isCurrent(storefront)) return;

    availableCouponList = [
      if (apiResponse.response?.statusCode == 200)
        for (final coupon in apiResponse.response!.data)
          Coupons.fromJson(coupon),
    ];
    notifyListeners();
  }

  int couponCurrentIndex = 0;
  void setCurrentIndex(int index) {
    couponCurrentIndex = index;
    notifyListeners();
  }

  Future<void> getSellerWiseCouponList(String slug, int offset) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await couponRepo!.getSellerCouponList(slug, offset);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isLoading = false;
      couponItemModel = CouponItemModel.fromJson(apiResponse.response!.data);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// The customer is on another storefront, whose cart is another cart: the coupon applied to the one they left, and the discount it gave,
  /// are not the new cart's. The lists load when their screen is opened.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async => forget();

  /// The coupons of a customer who left, and the code they typed.
  void forget() {
    _coupon = null;
    _discount = null;
    _couponCode = '';
    _isLoading = false;
    couponList = null;
    couponItemModel = null;
    availableCouponList = null;
    notifyListeners();
  }

  void removePrevCouponData() {
    _coupon = null;
    _isLoading = false;
    _discount = null;
    _couponCode = '';
  }
}
