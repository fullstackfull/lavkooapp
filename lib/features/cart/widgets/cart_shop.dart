import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_leaving.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_delivery_row.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_free_delivery.dart';
import 'package:syriapharmacy/features/cart/widgets/cart_line.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The part of the basket that one shop sends, on the page itself: who sends it, how far it is from
/// free delivery, what was taken, and how it is sent.
class CartShop extends StatelessWidget {
  const CartShop({
    super.key,
    required this.group,
    required this.isAsked,
    required this.isPointedAt,
    required this.showsFreeDelivery,
  });

  final CartGroup group;

  /// The customer asked to go on, so what is still missing is said out loud.
  final bool isAsked;

  /// Lit for a moment, where something here keeps the order from going on.
  final bool isPointedAt;
  final bool showsFreeDelivery;

  /// Whether the shop has shut for a while, so that nothing of it can be ordered.
  static bool isShut(BuildContext context, CartGroup group) {
    final shop = group.shop.shop;
    if (shop?.vacationEndDate == null) return false;

    return ShopHelper.isVacationActive(context,
            startDate: shop?.vacationStartDate,
            endDate: shop?.vacationEndDate,
            vacationDurationType: shop?.vacationDurationType,
            vacationStatus: shop?.vacationStatus,
            isInHouseSeller: shop?.id == 0) ||
        (shop?.temporaryClose ?? false);
  }

  /// Whether each shop says how it sends, and this one asks for one way for all that is taken from it.
  static bool isSentByShop(BuildContext context, CartGroup group) =>
      context.read<SplashController>().configModel!.shippingMethod ==
          'sellerwise_shipping' &&
      group.shop.shippingType == 'order_wise' &&
      group.isCarried;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final offer = group.freeDelivery;
    final isUnsent = isSentByShop(context, group) &&
        context.watch<ShippingController>().isUnsent(group.id);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (group.shop.shopInfo?.isNotEmpty ?? false)
        _ShopHead(group: group, isShut: isShut(context, group)),
      if (showsFreeDelivery && offer != null && group.isCarried)
        Padding(
          padding: const EdgeInsets.fromLTRB(
              LavkooPage.gutter, 6, LavkooPage.gutter, 14),
          child: CartFreeDelivery(offer: offer),
        ),
      LavkooLeaving<CartModel>(
        members: group.lines,
        idOf: (line) => line.id,
        builder: (context, line, at) => Column(children: [
          if (at > 0)
            Divider(
              height: 13,
              thickness: 1,
              indent: 118,
              endIndent: LavkooPage.gutter,
              color: look.garden.line,
            ),
          CartLine(
            line: line,
            index: context.read<CartController>().cartList.indexOf(line),
            isPointedAt: isPointedAt && line == group.tooFewOf,
          ),
        ]),
      ),
      if (group.isTooLittle) _LeastAmount(group: group),
      if (isSentByShop(context, group))
        CartDeliveryRow(
          groupId: group.id,
          sellerId: group.shop.id,
          isMissing: isUnsent && isAsked,
        ),
    ]);
  }
}

/// Who sends the lines under it: its picture with the lamp that takes all of them, and the way into it.
class _ShopHead extends StatelessWidget {
  const _ShopHead({required this.group, required this.isShut});

  final CartGroup group;
  final bool isShut;

  static const double _medal = 46;

  void _open(BuildContext context) {
    final line = group.shop;
    final config = context.read<SplashController>().configModel;
    if (line.sellerIs == 'admin') {
      RouterHelper.getTopSellerRoute(
        action: RouteAction.push,
        sellerId: 0,
        slug: config?.inHouseShop?.slug,
        fromMore: false,
        temporaryClose: config?.inhouseTemporaryClose?.status ?? false,
        vacationStatus: config?.inhouseVacationAdd?.status,
        vacationEndDate: config?.inhouseVacationAdd?.vacationEndDate,
        vacationStartDate: config?.inhouseVacationAdd?.vacationStartDate,
        vacationDurationType: config?.inhouseVacationAdd?.vacationDurationType,
        name: config?.inHouseShop?.name,
        banner: config?.inHouseShop?.bannerFullUrl?.path,
        image: config?.inHouseShop?.imageFullUrl?.path,
      );
      return;
    }
    final shop = line.shop;
    RouterHelper.getTopSellerRoute(
      action: RouteAction.push,
      slug: shop?.slug,
      sellerId: shop?.sellerId,
      temporaryClose: shop?.temporaryClose,
      vacationStatus: shop?.vacationStatus,
      vacationEndDate: shop?.vacationEndDate,
      vacationStartDate: shop?.vacationStartDate,
      vacationDurationType: shop?.vacationDurationType,
      name: shop?.name,
      banner: shop?.bannerFullUrl?.path,
      image: shop?.imageFullUrl?.path,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final cart = context.watch<CartController>();
    final name = group.shop.shopInfo!;
    final picture = group.shop.sellerIs == 'admin'
        ? context
            .read<SplashController>()
            .configModel
            ?.inHouseShop
            ?.imageFullUrl
            ?.path
        : group.shop.shop?.imageFullUrl?.path;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 10),
      child: Row(children: [
        SizedBox(
          width: _medal + 18,
          height: _medal + 12,
          child: Stack(children: [
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: LavkooMedal(
                size: _medal,
                child: LavkooPictureOrLetter(name: name, picture: picture),
              ),
            ),
            PositionedDirectional(
              start: 0,
              top: 0,
              child: LavkooTick(
                label: name,
                isChosen: group.areAllChosen,
                isAsking:
                    group.lines.any((line) => cart.isBeingChosen(line.id)),
                onTap: () => cart.addRemoveCartSelectedItem(
                    [for (final line in group.lines) line.id!],
                    !group.areAllChosen),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: InkWell(
            onTap: () => _open(context),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tajawalHeavy.copyWith(
                              fontSize: 17, height: 1.3, color: palette.text)),
                      if (isShut)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: LavkooStatus(
                              getTranslated('store_is_closed', context)!,
                              tone: LavkooTone.waiting),
                        )
                      else
                        Text(countOfItems(context, group.lines.length),
                            style: textRegular.copyWith(
                                fontSize: 13,
                                height: 1.5,
                                color: palette.mutedText)),
                    ],
                  ),
                ),
                Icon(forwardChevron(context),
                    size: 20, color: palette.mutedText),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// From how much on the shop sends anything, while what is taken from it is less.
class _LeastAmount extends StatelessWidget {
  const _LeastAmount({required this.group});

  final CartGroup group;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 2, LavkooPage.gutter, 12),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: LavkooStatus(
            '${getTranslated('minimum_order_amount_is', context)} '
            '${inOnePiece(PriceConverter.convertPrice(context, group.shop.minimumOrderAmountInfo))}',
            tone: LavkooTone.waiting,
          ),
        ),
      );
}
