import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_ordering.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_quantity.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a product is ordered with: how many of it, and one button that says what it does and what
/// that costs. Once so many of it are in the basket the button leads there.
class ProductOrder extends StatefulWidget {
  const ProductOrder(
      {super.key, required this.choice, this.onAdded, this.leave});

  final ProductChoice choice;

  /// Called once the shop has it in the basket.
  final VoidCallback? onAdded;

  /// See [ProductOrdering.leave].
  final VoidCallback? leave;

  @override
  State<ProductOrder> createState() => ProductOrderState();
}

class ProductOrderState extends State<ProductOrder> {
  static const double _height = 56;

  String? _refusal;

  /// While the button still says what came of the last order, nothing else takes its place.
  bool _isTelling = false;
  Timer? _told;

  @override
  void dispose() {
    _told?.cancel();
    super.dispose();
  }

  void _tell(String? refusal) {
    if (mounted && refusal != _refusal) setState(() => _refusal = refusal);
  }

  Future<bool?> _give(
      Future<bool?> Function(ProductOrdering ordering) order) async {
    setState(() {
      _refusal = null;
      _isTelling = true;
    });
    final isDone = await order(ProductOrdering(context,
        choice: widget.choice, tell: _tell, leave: widget.leave));
    if (!mounted) return isDone;
    if (isDone == null && _refusal != null) LavkooTouch.error();
    _told?.cancel();
    _told = Timer(
        LavkooOrderButton.answerTime, () => setState(() => _isTelling = false));
    return isDone;
  }

  Future<bool?> _add() async {
    final isDone = await _give((ordering) => ordering.toTheBasket());
    if (isDone ?? false) widget.onAdded?.call();
    return isDone;
  }

  /// Orders just this, past the basket.
  Future<bool?> buyNow() => _give((ordering) => ordering.buyNow());

  void _openBasket() {
    widget.leave?.call();
    RouterHelper.getCartScreenRoute(action: RouteAction.push);
  }

  @override
  Widget build(BuildContext context) {
    final basket = context.watch<CartController>();
    final choice = widget.choice;

    return Column(mainAxisSize: MainAxisSize.min, children: [
      OrderRefusal(_refusal),
      if (ProductOrdering.isShopClosed(context, choice.product))
        _Closed()
      else if (choice.isGone)
        _Restock(
            choice: choice,
            isBusy: basket.addToCartLoading,
            onAsk: () => _give((ordering) => ordering.tellWhenBack()))
      else
        Row(children: [
          Expanded(
            flex: 5,
            child: ProductQuantity(
                choice: choice, isBusy: basket.addToCartLoading, tell: _tell),
          ),
          const SizedBox(width: 10),
          Expanded(flex: 7, child: _button(basket)),
        ]),
    ]);
  }

  Widget _button(CartController basket) {
    final look = LavkooLook.of(context);
    final inBasket = widget.choice.lineIn(basket.cartList)?.quantity;
    if (inBasket == widget.choice.quantity && !_isTelling) {
      return LavkooButton(
        look: look,
        label: getTranslated('view_the_cart', context) ?? '',
        icon: const Icon(Icons.shopping_bag_outlined),
        isQuiet: true,
        height: _height,
        onTap: _openBasket,
      );
    }

    return LavkooOrderButton(
      look: look,
      label: getTranslated(
              inBasket == null ? 'add_to_cart' : 'update_cart', context) ??
          '',
      doneLabel: getTranslated('added_to_cart', context),
      failedLabel: getTranslated('try_again', context),
      note: LavkooMoney(writtenTotalOf(context, widget.choice),
          size: 15, color: look.palette.onPrimary),
      isBusy: basket.addToCartLoading,
      height: _height,
      onOrder: _add,
    );
  }
}

/// The second way to buy: just this product, past the basket. It is not there while the product
/// cannot be ordered.
class BuyNow extends StatelessWidget {
  const BuyNow({super.key, required this.choice, required this.order});

  final ProductChoice choice;

  /// Where the order is given, and refused in words.
  final GlobalKey<ProductOrderState> order;

  @override
  Widget build(BuildContext context) =>
      choice.isGone || ProductOrdering.isShopClosed(context, choice.product)
          ? const SizedBox.shrink()
          : LavkooOrderButton(
              look: LavkooLook.of(context),
              label: getTranslated('buy_now', context) ?? '',
              failedLabel: getTranslated('try_again', context),
              isQuiet: true,
              isBusy: context.watch<CartController>().addToCartLoading,
              onOrder: () async => order.currentState?.buyNow(),
            );
}

/// In place of the button while the shop of the product takes no orders.
class _Closed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return SizedBox(
      height: 48,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.nightlight_outlined, size: 20, color: palette.mutedText),
        const SizedBox(width: 10),
        Flexible(
          child: Text(getTranslated('this_shop_is_close_now', context) ?? '',
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
        ),
      ]),
    );
  }
}

/// What is left to ask for when nothing is left to sell.
class _Restock extends StatelessWidget {
  const _Restock(
      {required this.choice, required this.isBusy, required this.onAsk});

  final ProductChoice choice;
  final bool isBusy;
  final Future<bool?> Function() onAsk;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    if (choice.isWaitedFor) {
      return LavkooButton(
        look: look,
        label: getTranslated('restock_requested', context) ?? '',
        icon: const Icon(Icons.notifications_active_outlined),
        isQuiet: true,
        onTap: null,
      );
    }
    return LavkooOrderButton(
      look: look,
      label: getTranslated('request_restock', context) ?? '',
      doneLabel: getTranslated('restock_requested', context),
      failedLabel: getTranslated('try_again', context),
      icon: const Icon(Icons.notifications_none_rounded),
      isBusy: isBusy,
      onOrder: onAsk,
    );
  }
}
