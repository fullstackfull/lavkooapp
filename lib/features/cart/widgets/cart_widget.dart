import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_quantity_button_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:provider/provider.dart';

/// One line of the cart: the product, what was chosen of it, its price and how many. It slides aside to be taken out.
class CartWidget extends StatelessWidget {
  final CartModel? cartModel;
  final int index;
  final bool fromCheckout;

  /// Lit for a moment, when this line is what keeps the order from going on.
  final bool isLit;
  final bool isValidate;

  const CartWidget({
    super.key,
    this.cartModel,
    required this.index,
    required this.fromCheckout,
    required this.isLit,
    required this.isValidate,
  });

  void _open() => RouterHelper.getProductDetailsRoute(
      action: RouteAction.push,
      productId: cartModel?.productId,
      slug: cartModel?.slug);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final item = cartModel!;
    final info = item.productInfo;
    final smallest = info?.minimumOrderQty ?? 1;
    final isTooFew = smallest > 1 && (item.quantity ?? 0) < smallest;
    final isChecked = item.isChecked ?? false;
    final isShut = item.shop?.vacationStatus != null &&
        item.shop?.temporaryClose != null &&
        (item.shop!.temporaryClose! || item.shop!.vacationStatus!);
    final isGone = item.isProductAvailable == 0;
    final ink = isShut || isGone ? palette.mutedText : palette.text;

    return Consumer<CartController>(builder: (context, cart, _) {
      void remove() => cart.removeFromCartAPI(item.id, index);

      return Slidable(
        key: ValueKey('slide-${item.id}'),
        endActionPane: ActionPane(
            extentRatio: .25,
            motion: const ScrollMotion(),
            children: [
              SlidableAction(
                  onPressed: (_) => remove(),
                  backgroundColor: Color.alphaBlend(
                      palette.error.withValues(alpha: .1), palette.surface),
                  foregroundColor: palette.error,
                  icon: Icons.delete_outline_rounded,
                  label: getTranslated('delete', context)),
            ]),
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration,
          color: isTooFew && isLit
              ? palette.error.withValues(alpha: .08)
              : palette.error.withValues(alpha: 0),
          padding: const EdgeInsetsDirectional.fromSTEB(4, 12, 14, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Checkbox(
                value: isChecked,
                semanticLabel: item.name,
                onChanged: (_) async {
                  showDialog(
                      context: context,
                      builder: (_) => const CustomLoaderWidget());
                  await cart.addRemoveCartSelectedItem([item.id!], !isChecked);
                  Navigator.of(Get.context!).pop();
                },
              ),
            ),
            InkWell(
              onTap: _open,
              borderRadius: look.innerCorners,
              child: ClipRRect(
                borderRadius: look.innerCorners,
                child: SizedBox.square(
                  dimension: 96,
                  child: Stack(fit: StackFit.expand, children: [
                    ColoredBox(
                      color: palette.surfaceAlt,
                      child: Opacity(
                        opacity: isGone ? .4 : 1,
                        child: CustomImageWidget(
                            image: '${info?.thumbnailFullUrl?.path}'),
                      ),
                    ),
                    if (isGone)
                      Center(
                        child: Text(getTranslated('not_available', context)!,
                            textAlign: TextAlign.center,
                            style: textBold.copyWith(
                                fontSize: 12.5, color: palette.text)),
                      ),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: _open,
                      child: Text(item.name!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                              fontSize: 14.5, height: 1.45, color: ink)),
                    ),
                    if (item.variant?.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(item.variant!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textRegular.copyWith(
                                fontSize: 12.5, color: palette.mutedText)),
                      ),
                    if (item.shippingType != 'order_wise')
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                            '${getTranslated('shipping_cost', context)}: ${PriceConverter.convertPrice(context, item.shippingCost)}',
                            style: textRegular.copyWith(
                                fontSize: 12.5, color: palette.mutedText)),
                      ),
                    if (item.quantity! > info!.totalCurrentStock! &&
                        item.productType == 'physical')
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: LavkooStatus(
                            getTranslated('out_of_stock', context)!,
                            tone: LavkooTone.bad),
                      ),
                    if (isTooFew)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: LavkooStatus(
                            '${getTranslated('minimum_order_quantity', context)} $smallest',
                            tone: isValidate && isChecked
                                ? LavkooTone.bad
                                : LavkooTone.waiting),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                              PriceConverter.convertPrice(context, item.price,
                                  discount: item.discount,
                                  discountType: 'amount'),
                              style: tajawalHeavy.copyWith(
                                  fontSize: 16.5,
                                  color: isShut || isGone
                                      ? palette.mutedText
                                      : palette.primary)),
                          if (item.discount! > 0)
                            CrossedOutText(
                                PriceConverter.convertPrice(
                                    context, item.price),
                                style: textRegular.copyWith(
                                    fontSize: 12.5,
                                    color: palette.mutedText)),
                        ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      // On a narrow phone with large letters it draws in rather than stand over the edge.
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _CartQuantityControlsWidget(
                                cartModel: item, index: index),
                          ),
                        ),
                      ),
                      // At the smallest quantity the minus of the pill is a bin already.
                      if (item.quantity != info.minimumOrderQty)
                        IconButton(
                          tooltip: getTranslated('delete', context),
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 21, color: palette.mutedText),
                          onPressed: remove,
                        ),
                    ]),
                  ]),
            ),
          ]),
        ),
      );
    });
  }
}

/// How many, between a minus and a plus; the side that waits for the shop's answer turns.
class _CartQuantityControlsWidget extends StatelessWidget {
  final CartModel cartModel;
  final int index;
  const _CartQuantityControlsWidget(
      {required this.cartModel, required this.index});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final waiting = SizedBox.square(
      dimension: 44,
      child: Center(
        child: SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
                color: palette.primary, strokeWidth: 2)),
      ),
    );
    Widget side(bool isIncrement) => CartQuantityButton(
        isIncrement: isIncrement,
        index: index,
        quantity: cartModel.quantity,
        maxQty: cartModel.productInfo?.totalCurrentStock,
        cartModel: cartModel,
        minimumOrderQuantity: cartModel.productInfo!.minimumOrderQty,
        digitalProduct: cartModel.productType == 'digital');

    return DecoratedBox(
      decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius:
              BorderRadius.circular(look.shape.radiusButton.clamp(0, 22))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (cartModel.decrement ?? false) waiting else side(false),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 24),
          child: Text('${cartModel.quantity}',
              textAlign: TextAlign.center,
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
        ),
        if (cartModel.increment ?? false) waiting else side(true),
      ]),
    );
  }
}
