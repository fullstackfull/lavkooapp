import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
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

  static const double _mark = 68;

  /// How far the mark stands over the foot of the cover.
  static const double _overTheCover = 40;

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
    final name = (isOwn ? own?.name : shop?.name) ?? '';
    final picture =
        isOwn ? own?.bannerFullUrl?.path : shop?.bannerFullUrl?.path;
    final address = shop?.address?.trim() ?? '';
    final cover = isHomePage ? 96.0 : 128.0;

    return Padding(
      padding: isHomePage
          ? EdgeInsetsDirectional.only(
              start: index == 0 ? 16 : 12, end: index + 1 == length ? 16 : 0)
          : const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: LavkooPane(
        padding: EdgeInsets.zero,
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
        child: ClipRRect(
          borderRadius: look.cardCorners,
          child: Stack(children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: cover,
              child: picture?.trim().isEmpty ?? true
                  ? LavkooDrawnStage(seed: seedOf(name))
                  : CustomImageWidget(image: picture!),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14, cover - _overTheCover, 14, 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShopFace(
                        size: _mark,
                        name: name,
                        isShut: isClosed || isAway,
                        picture: (isOwn
                                ? own?.imageFullUrl?.path
                                : shop?.imageFullUrl?.path) ??
                            ''),
                    const SizedBox(height: 10),
                    Row(children: [
                      Flexible(
                        child: LavkooName(name,
                            maxLines: 1,
                            style: tajawalHeavy.copyWith(
                                fontSize: 17,
                                height: 1.35,
                                color: palette.text)),
                      ),
                      // The platform vouches for its own store and no other: being approved to trade is not the same as
                      // being verified.
                      if (isOwn) ...[
                        const SizedBox(width: 5),
                        Icon(Icons.verified_rounded,
                            size: 17, color: look.garden.good),
                      ],
                    ]),
                    if (address.isNotEmpty)
                      Text(address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: directionOf(address),
                          textAlign: beginningOf(context),
                          style: textRegular.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: palette.mutedText)),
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
                              label: countedWords(context,
                                  sellerModel?.productCount ?? 0, 'items',
                                  written: NumberFormat.compact()
                                      .format(sellerModel?.productCount ?? 0))),
                        ]),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The mark of a shop in a niche, dimmed while the shop is shut.
class ShopFace extends StatelessWidget {
  const ShopFace(
      {super.key,
      required this.picture,
      required this.size,
      this.name = '',
      this.isShut = false});

  final String picture;

  /// How high the niche is; it is a little narrower.
  final double size;

  /// Its first letter stands for a mark the shop did not give.
  final String name;
  final bool isShut;

  static const double _narrower = .84;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Center(
          child: Opacity(
            opacity: isShut ? .5 : 1,
            child: LavkooNiche(
              width: size * _narrower,
              height: size,
              child: LavkooMarkPlate.filled(name: name, mark: picture),
            ),
          ),
        ),
      );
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
