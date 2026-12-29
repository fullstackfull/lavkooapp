import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/shipping_method_dialog.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';

/// What can be ordered of a product, the same from its page and from the sheet a card opens.
///
/// Each order answers true once the shop did it, false when it did not, and null when it was not
/// asked. Where the reason is known it is [tell]ed in words.
class ProductOrdering {
  const ProductOrdering(this.context,
      {required this.choice, required this.tell, this.leave});

  final BuildContext context;
  final ProductChoice choice;
  final ValueChanged<String> tell;

  /// Closes the sheet the order was given in before another page comes over it.
  final VoidCallback? leave;

  ProductDetailsModel get _product => choice.product;
  CartController get _basket => context.read<CartController>();
  bool get _isLoggedIn => context.read<AuthController>().isLoggedIn();

  String _words(String key) => getTranslated(key, context) ?? '';

  /// Whether its shop takes no orders at the moment.
  static bool isShopClosed(BuildContext context, ProductDetailsModel product) {
    final isInHouse = product.addedBy == 'admin';
    final shop = product.seller?.shop;
    final isOnVacation = ShopHelper.isVacationActive(
      context,
      startDate: shop?.vacationStartDate,
      endDate: shop?.vacationEndDate,
      vacationDurationType: shop?.vacationDurationType,
      vacationStatus: shop?.vacationStatus,
      isInHouseSeller: isInHouse,
    );
    final isShut = isInHouse
        ? context
            .read<SplashController>()
            .configModel
            ?.inhouseTemporaryClose
            ?.status
        : shop?.temporaryClose;

    return isOnVacation || (isShut ?? false);
  }

  /// Why the shop need not be asked at all.
  String? get _refusal {
    if (isShopClosed(context, _product)) {
      return _words('this_shop_is_close_now');
    }
    if (choice.isPhysical && choice.stock < choice.least) {
      return _words('out_of_stock');
    }
    if (choice.quantity < choice.least) {
      return '${_words('to_order_this_item_minimum_order_quantity_is')} ${choice.least}';
    }
    return null;
  }

  Future<ApiResponseModel> _send({int buyNow = 0}) => _basket.addToCartAPI(
      choice.order, context, _product.choiceOptions ?? const [], choice.options,
      buyNow: buyNow, isQuiet: true);

  bool _answered(ApiResponseModel answer) {
    if (answer.refusal case final refusal?) tell(refusal);
    return answer.isDone;
  }

  Future<bool?> toTheBasket() async {
    if (_refusal case final refusal?) {
      tell(refusal);
      return null;
    }
    return _answered(await _send());
  }

  Future<bool?> buyNow() async {
    final asksToSignIn =
        context.read<SplashController>().configModel?.guestCheckOut == 0 &&
            !_isLoggedIn;
    if (asksToSignIn) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => const NotLoggedInBottomSheetWidget(
            fromPage: RouterHelper.productDetailsScreen),
      );
      return null;
    }
    if (_refusal case final refusal?) {
      tell(refusal);
      return null;
    }

    final answer = await _send(buyNow: 1);
    final isDone = _answered(answer);
    if (isDone) _goToCheckout(answer.response?.data);
    return isDone;
  }

  /// The shop has the product, and may still ask by which way it shall be delivered.
  void _goToCheckout(dynamic answer) {
    leave?.call();
    if (answer['status'] != 2) {
      _openCheckout(CartModel.fromJson(answer['cart']), 0);
      return;
    }

    showModalBottomSheet(
      context: Get.context!,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChooseShippingMethodDialog(
        [
          for (final way in answer['shipping_method_list'])
            ShippingMethodModel.fromJson(way),
        ],
        choice.order,
        _product.choiceOptions ?? const [],
        choice.options,
        (_, line, delivery) => _openCheckout(line, delivery),
        name: _product.name,
        photo: choice.photo,
      ),
    );
  }

  static void _openCheckout(CartModel line, double delivery) {
    final quantity = line.quantity ?? 0;
    final discount = line.discount ?? 0;
    final isPhysical = line.productType == 'physical';
    final saved = line.freeDeliveryOrderAmount?.shippingCostSaved ?? 0;

    RouterHelper.getCheckoutScreenRoute(
      action: RouteAction.push,
      cartList: [line],
      fromProductDetails: false,
      totalOrderAmount: ((line.price ?? 0) - discount) * quantity,
      shippingFee: delivery + (line.shippingCost ?? 0) - saved,
      discount: discount * quantity,
      tax: line.taxModel == 'exclude' ? (line.tax ?? 0) * quantity : 0,
      sellerId: null,
      onlyDigital: !isPhysical,
      hasPhysical: isPhysical,
      quantity: quantity,
    );
  }

  /// Asks to be told when this kind is there again, which the shop does for whoever is signed in.
  Future<bool?> tellWhenBack() async {
    if (!_isLoggedIn) {
      tell(_words('to_request_the_restock'));
      return null;
    }

    final answer = await _basket.restockRequest(choice.order, context,
        _product.choiceOptions ?? const [], choice.options,
        variationType: choice.kind, isQuiet: true);
    return _answered(answer);
  }
}
