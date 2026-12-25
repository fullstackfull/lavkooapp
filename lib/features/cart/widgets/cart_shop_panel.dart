import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_widget.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/widgets/shipping_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/custom_loader_widget.dart';

/// The part of the cart that one shop sends: what was taken from it, how it is sent, and what is still missing before it can be.
class CartShopPanel extends StatelessWidget {
  const CartShopPanel({
    super.key,
    required this.seller,
    required this.items,
    required this.indexes,
    required this.sellerIndex,
    required this.isValidated,
    required this.isLit,
    required this.showsFreeDelivery,
    required this.fromCheckout,
    required this.onOpenShop,
  });

  final CartModel seller;
  final List<CartModel> items;

  /// Where each of [items] stands in the whole cart.
  final List<int> indexes;
  final int sellerIndex;

  /// The customer asked to go on, so what is missing is said out loud.
  final bool isValidated;
  final bool isLit;
  final bool showsFreeDelivery;
  final bool fromCheckout;
  final VoidCallback onOpenShop;

  Future<void> _choose(BuildContext context) async {
    showDialog(context: context, builder: (_) => const CustomLoaderWidget());
    await context.read<CartController>().addRemoveCartSelectedItem(
        [for (final item in items) item.id!], !seller.isGroupChecked!);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(Get.context!).pop();
    });
  }

  bool _isShut(BuildContext context) {
    final shop = seller.shop;
    if (shop?.vacationEndDate == null) return false;

    return ShopHelper.isVacationActive(context,
            startDate: shop?.vacationStartDate,
            endDate: shop?.vacationEndDate,
            vacationDurationType: shop?.vacationDurationType,
            vacationStatus: shop?.vacationStatus,
            isInHouseSeller: shop?.id == 0) ||
        (shop?.temporaryClose ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final shipping = context.watch<ShippingController>();
    final cost = [
      for (final item in items)
        if (item.isChecked ?? false)
          (item.price! - item.discount!) * item.quantity!
    ].fold(0.0, (sum, one) => sum + one);
    final hasPhysical =
        items.any((item) => item.productType == 'physical' && item.isChecked!);
    final isShippedByShop =
        context.read<SplashController>().configModel!.shippingMethod ==
                'sellerwise_shipping' &&
            seller.shippingType == 'order_wise';
    final isTooLittle = seller.minimumOrderAmountInfo! > cost;
    final isUnsent = isShippedByShop &&
        (shipping.shippingList?.isNotEmpty ?? false) &&
        shipping.shippingList?[sellerIndex].shippingIndex == -1 &&
        seller.isGroupItemChecked == true;
    final isMissing = isTooLittle || isUnsent;
    final offer = seller.freeDeliveryOrderAmount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: AnimatedContainer(
        duration: LavkooMotion.of(context).duration,
        decoration: look.card.copyWith(
          color: isLit && isMissing
              ? Color.alphaBlend(
                  palette.error.withValues(alpha: .08), palette.surface)
              : null,
          border: isValidated && isMissing
              ? Border.all(color: palette.error, width: 1.4)
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: look.cardCorners,
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (seller.shopInfo!.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 14, 0),
                child: Row(children: [
                  Checkbox(
                      value: seller.isGroupChecked,
                      semanticLabel: seller.shopInfo,
                      onChanged: (_) => _choose(context)),
                  Expanded(
                    child: InkWell(
                      onTap: onOpenShop,
                      borderRadius: BorderRadius.circular(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(children: [
                          Icon(Icons.storefront_outlined,
                              size: 19, color: palette.mutedText),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(seller.shopInfo!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textBold.copyWith(
                                    fontSize: 15, color: palette.text)),
                          ),
                          const SizedBox(width: 6),
                          Text('(${items.length})',
                              style: textMedium.copyWith(
                                  fontSize: 13, color: palette.mutedText)),
                        ]),
                      ),
                    ),
                  ),
                  if (_isShut(context)) ...[
                    const SizedBox(width: 8),
                    LavkooStatus(getTranslated('store_is_closed', context)!,
                        tone: LavkooTone.bad),
                  ],
                ]),
              ),
            if (showsFreeDelivery &&
                offer?.status == 1 &&
                hasPhysical &&
                seller.isGroupItemChecked!)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: CartFreeDelivery(offer: offer!),
              ),
            for (final (at, item) in items.indexed) ...[
              if (at > 0)
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: palette.border.withValues(alpha: .7)),
              CartWidget(
                  key: ValueKey(item.id),
                  cartModel: item,
                  index: indexes[at],
                  fromCheckout: fromCheckout,
                  isLit: isLit,
                  isValidate: isValidated),
            ],
            if (isTooLittle)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 18, color: palette.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        '${getTranslated('minimum_order_amount_is', context)} '
                        '${PriceConverter.convertPrice(context, seller.minimumOrderAmountInfo)}',
                        style: textMedium.copyWith(
                            fontSize: 13, color: palette.error)),
                  ),
                ]),
              ),
            if (isShippedByShop && hasPhysical) ...[
              Divider(height: 1, color: palette.border),
              CartShippingRow(
                  groupId: seller.cartGroupId,
                  sellerIndex: sellerIndex,
                  sellerId: seller.id),
            ],
          ]),
        ),
      ),
    );
  }
}

/// How the order is sent, or that it has to be chosen; it opens the ways there are.
class CartShippingRow extends StatelessWidget {
  const CartShippingRow(
      {super.key,
      required this.groupId,
      required this.sellerIndex,
      required this.sellerId});

  final String? groupId;
  final int sellerIndex;
  final int? sellerId;

  @override
  Widget build(BuildContext context) {
    final shipping = context.watch<ShippingController>();
    final list = shipping.shippingList;
    final ways =
        list != null && list.length > sellerIndex ? list[sellerIndex] : null;
    final at = ways?.shippingIndex ?? -1;
    final chosen = ways?.shippingMethodList != null &&
            shipping.chosenShippingList.isNotEmpty &&
            at >= 0 &&
            at < ways!.shippingMethodList!.length
        ? ways.shippingMethodList![at]
        : null;

    return LavkooRow(
      icon: Icons.local_shipping_outlined,
      title: chosen?.title ?? getTranslated('choose_shipping_method', context)!,
      subtitle: chosen == null
          ? null
          : '${getTranslated('shipping_time', context)}: ${chosen.duration}',
      value: chosen == null
          ? null
          : PriceConverter.convertPrice(context, chosen.cost),
      onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => ShippingMethodBottomSheetWidget(
              groupId: groupId, sellerIndex: sellerIndex, sellerId: sellerId)),
    );
  }
}

/// How far the cart is from being sent for nothing.
class CartFreeDelivery extends StatelessWidget {
  const CartFreeDelivery({super.key, required this.offer});

  final FreeDeliveryOrderAmount offer;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final share = ((offer.percentage ?? 0) / 100).clamp(0.0, 1.0);
    final isReached = share >= 1;
    final motion = LavkooMotion.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(
            isReached
                ? Icons.check_circle_rounded
                : Icons.local_shipping_outlined,
            size: 19,
            color: isReached ? palette.success : palette.accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              isReached
                  ? getTranslated('you_got_free_delivery', context)!
                  : [
                      if ((offer.amountNeed ?? 0) > 0)
                        '\u2066${PriceConverter.convertPrice(context, offer.amountNeed)}\u2069',
                      getTranslated('add_more_for_free_delivery', context),
                    ].join(' '),
              style: textMedium.copyWith(
                  fontSize: 13,
                  height: 1.5,
                  color: isReached ? palette.success : palette.text)),
        ),
      ]),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: share),
          duration: motion.duration * 2,
          curve: motion.curve,
          builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: isReached ? palette.success : palette.accent,
              backgroundColor: palette.surfaceAlt),
        ),
      ),
    ]);
  }
}
