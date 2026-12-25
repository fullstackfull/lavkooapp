import 'dart:async';

import 'package:add_to_cart_animation/add_to_cart_animation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/product_details/widgets/cart_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_buy_bar.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/product_helper.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class BottomCartWidget extends StatefulWidget {
  final ProductDetailsModel? product;
  final GlobalKey<CartIconKey>? cartDetailsKey;
  final Function()? onAddToCart;

  const BottomCartWidget({
    super.key,
    required this.product,
    this.cartDetailsKey,
    this.onAddToCart,
  });

  @override
  State<BottomCartWidget> createState() => BottomCartWidgetState();
}

class BottomCartWidgetState extends State<BottomCartWidget> {
  bool vacationIsOn = false;
  bool temporaryClose = false;

  @override
  void initState() {
    super.initState();

    vacationIsOn = ShopHelper.isVacationActive(
      context,
      startDate: widget.product?.seller?.shop?.vacationStartDate,
      endDate: widget.product?.seller?.shop?.vacationEndDate,
      vacationDurationType: widget.product?.seller?.shop?.vacationDurationType,
      vacationStatus: widget.product?.seller?.shop?.vacationStatus,
      isInHouseSeller: widget.product?.addedBy == 'admin',
    );

    if (widget.product?.addedBy == 'admin') {
      if (widget.product != null &&
          (Provider.of<SplashController>(context, listen: false)
                  .configModel
                  ?.inhouseTemporaryClose
                  ?.status ??
              false)) {
        temporaryClose = true;
      } else {
        temporaryClose = false;
      }
    } else {
      if (widget.product != null &&
          widget.product!.seller != null &&
          widget.product!.seller!.shop!.temporaryClose!) {
        temporaryClose = true;
      } else {
        temporaryClose = false;
      }
    }
  }

  /// The bar says "added" for a moment, once the server has the product in the cart.
  bool _isAdded = false;
  Timer? _said;

  @override
  void dispose() {
    _said?.cancel();
    super.dispose();
  }

  void _showAdded() {
    if (!mounted) return;
    setState(() => _isAdded = true);
    _said?.cancel();
    _said = Timer(
        LavkooOrderButton.answerTime, () => setState(() => _isAdded = false));
  }

  /// Opens the sheet in which a kind and a number are chosen.
  void choose() {
    if (vacationIsOn || temporaryClose) {
      showCustomSnackBarWidget(
          getTranslated('this_shop_is_close_now', context), context,
          snackBarType: SnackBarType.error);
    } else {
      showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (con) => CartBottomSheetWidget(
                product: widget.product,
                callback: () {
                  showCustomSnackBarWidget(
                      getTranslated('added_to_cart', context), context,
                      snackBarType: SnackBarType.success);
                  widget.onAddToCart?.call();
                  _showAdded();
                },
              ));
    }
  }

  String _price(BuildContext context) {
    final product = widget.product;
    final clearance = product?.clearanceSale;
    final isCleared = (clearance?.discountAmount ?? 0) > 0;

    return PriceConverter.convertPrice(
      context,
      ProductHelper.getProductPriceRange(product).start,
      discount: isCleared ? clearance?.discountAmount : product?.discount,
      discountType: isCleared ? clearance?.discountType : product?.discountType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    return LavkooBuyBar(
      look: look,
      price: _price(context),
      isAdded: _isAdded,
      onOpenBasket: () =>
          RouterHelper.getCartScreenRoute(action: RouteAction.push),
      onBuy: choose,
    );
  }
}
