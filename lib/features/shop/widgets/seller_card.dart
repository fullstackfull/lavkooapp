import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/shop/domain/models/seller_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// A shop among others: its own cover and mark, where it is, what is said of it and how much it sells.
class SellerCard extends StatelessWidget {
  final Seller? sellerModel;
  final bool isHomePage;
  final int index;
  final int length;
  const SellerCard(
      {super.key,
      this.sellerModel,
      this.isHomePage = false,
      required this.index,
      required this.length});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final shop = sellerModel?.shop;
    final isOwn = sellerModel?.id == 0;
    final own = context.read<SplashController>().configModel?.inHouseShop;
    final isClosed = shop?.temporaryClose ?? false;
    final isAway = ShopHelper.isVacationActive(context,
        startDate: shop?.vacationStartDate,
        endDate: shop?.vacationEndDate,
        vacationDurationType: shop?.vacationDurationType,
        vacationStatus: shop?.vacationStatus,
        isInHouseSeller: isOwn);
    final reviews = sellerModel?.ratingCount ?? 0;
    final average = sellerModel?.averageRating ?? 0;
    final cover = isHomePage ? 72.0 : 104.0;
    const mark = 64.0;

    return Padding(
      padding: isHomePage
          ? EdgeInsetsDirectional.only(
              start: index == 0 ? 16 : 12,
              end: index + 1 == length ? 16 : 0,
              bottom: 6)
          : const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: DecoratedBox(
        decoration: look.card,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: look.cardCorners,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => RouterHelper.getTopSellerRoute(
                action: RouteAction.push,
                slug: shop?.slug,
                sellerId: sellerModel?.id,
                temporaryClose: shop?.temporaryClose,
                vacationStatus: shop?.vacationStatus ?? false,
                vacationEndDate: shop?.vacationEndDate,
                vacationStartDate: shop?.vacationStartDate,
                vacationDurationType: shop?.vacationDurationType,
                name: shop?.name,
                banner: shop?.bannerFullUrl?.path,
                image: shop?.imageFullUrl?.path,
                totalProduct: sellerModel?.productCount,
                totalReview: sellerModel?.ratingCount,
                rating: sellerModel?.averageRating?.toString()),
            child: Stack(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: cover,
                  child: CustomImageWidget(
                      image: (isOwn
                              ? own?.bannerFullUrl?.path
                              : shop?.bannerFullUrl?.path) ??
                          ''),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: mark + 12),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 40),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Flexible(
                                      child: Text(
                                          (isOwn ? own?.name : shop?.name) ??
                                              '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: tajawalHeavy.copyWith(
                                              fontSize: 16,
                                              height: 1.3,
                                              color: palette.text)),
                                    ),
                                    // The platform vouches for its own store and no other: being approved to trade is not the same as
                                    // being verified.
                                    if (isOwn) ...[
                                      const SizedBox(width: 5),
                                      Icon(Icons.verified_rounded,
                                          size: 16, color: palette.accent),
                                    ],
                                  ]),
                                  if (shop?.address?.trim().isNotEmpty ?? false)
                                    Text(shop!.address!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textRegular.copyWith(
                                            fontSize: 12.5,
                                            height: 1.5,
                                            color: palette.mutedText)),
                                ]),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                            spacing: 14,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (isClosed || isAway)
                                LavkooStatus(
                                    getTranslated(
                                        isClosed
                                            ? 'temporary_closed'
                                            : 'close_for_now',
                                        context)!,
                                    tone: LavkooTone.bad),
                              if (reviews > 0)
                                ShopFact(
                                    icon: Icons.star_rounded,
                                    isStar: true,
                                    label: average > 0
                                        ? '${average.toStringAsFixed(1)} ($reviews)'
                                        : countedWords(
                                            context, reviews, 'ratings')),
                              ShopFact(
                                  icon: Icons.inventory_2_outlined,
                                  label:
                                      countedWords(context,
                                          sellerModel?.productCount ?? 0, 'items',
                                          written: NumberFormat.compact().format(
                                              sellerModel?.productCount ?? 0))),
                            ]),
                      ]),
                ),
              ]),
              PositionedDirectional(
                top: cover - 26,
                start: 14,
                child: ShopFace(
                    size: mark,
                    isShut: isClosed || isAway,
                    picture: (isOwn
                            ? own?.imageFullUrl?.path
                            : shop?.imageFullUrl?.path) ??
                        ''),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The mark of a shop on its cover, dimmed while the shop is shut.
class ShopFace extends StatelessWidget {
  const ShopFace(
      {super.key,
      required this.picture,
      required this.size,
      this.isShut = false});

  final String picture;
  final double size;
  final bool isShut;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final corner = look.shape.radiusCard.clamp(0, size * .32).toDouble();

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: look.palette.surface,
          borderRadius: BorderRadius.circular(corner),
          boxShadow: look.softShadow(1)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((corner - 3).clamp(0, corner)),
        child: Opacity(
            opacity: isShut ? .45 : 1,
            child:
                CustomImageWidget(image: picture, width: size, height: size)),
      ),
    );
  }
}

/// One thing that is known of a shop.
class ShopFact extends StatelessWidget {
  const ShopFact(
      {super.key,
      required this.icon,
      required this.label,
      this.isStar = false});

  final IconData icon;
  final String label;
  final bool isStar;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon,
          size: 17, color: isStar ? BrandColors.star : palette.mutedText),
      const SizedBox(width: 5),
      Flexible(
        child: Text(label,
            style: textMedium.copyWith(
                fontSize: 13, height: 1.4, color: palette.text)),
      ),
    ]);
  }
}
