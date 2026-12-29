import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/shop/domain/models/seller_model.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A shop in its street: its front, the light that falls out of its window while it is open, and on the pavement what is said of it.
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
    final shop = sellerModel?.shop;
    final isOwn = sellerModel?.id == 0;
    final own = context.read<SplashController>().configModel?.inHouseShop;
    final name = (isOwn ? own?.name : shop?.name) ?? '';
    final shut = ShopHelper.shutWords(context,
        isClosed: shop?.temporaryClose ?? false,
        isAway: ShopHelper.isVacationActive(context,
            startDate: shop?.vacationStartDate,
            endDate: shop?.vacationEndDate,
            vacationDurationType: shop?.vacationDurationType,
            vacationStatus: shop?.vacationStatus,
            isInHouseSeller: isOwn),
        until: shop?.vacationEndDate,
        vacationDurationType: shop?.vacationDurationType,
        isInHouseSeller: isOwn);

    return Padding(
      padding: isHomePage
          ? EdgeInsetsDirectional.only(
              start: index == 0 ? 16 : 14, end: index + 1 == length ? 16 : 0)
          : const EdgeInsets.fromLTRB(
              LavkooPage.gutter, 4, LavkooPage.gutter, 26),
      child: LavkooPress(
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
        outline: RoundOutline.all(24),
        gives: .985,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ShopFront(
            name: name,
            cover: (isOwn
                    ? own?.bannerFullUrl?.path
                    : shop?.bannerFullUrl?.path) ??
                '',
            mark:
                (isOwn ? own?.imageFullUrl?.path : shop?.imageFullUrl?.path) ??
                    '',
            isOfficial: isOwn,
            shut: shut,
            window: isHomePage ? 106 : 138,
            nameSize: isHomePage ? 16 : 19,
          ),
          LightOnTheFloor(height: 16, strength: shut == null ? 1 : 0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _OnThePavement(sellerModel),
          ),
        ]),
      ),
    );
  }
}

/// What others gave the shop, how much it sells and where it is.
class _OnThePavement extends StatelessWidget {
  const _OnThePavement(this.seller);

  final Seller? seller;

  @override
  Widget build(BuildContext context) {
    final reviews = seller?.ratingCount ?? 0;
    final average = seller?.averageRating ?? 0;
    final products = seller?.productCount ?? 0;
    final address = seller?.shop?.address?.trim() ?? '';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          spacing: 16,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (reviews > 0)
              LavkooRated(average: average.toDouble(), reviews: reviews),
            ShopFact(
                icon: Icons.inventory_2_outlined,
                label: countedWords(context, products, 'items',
                    written: NumberFormat.compact().format(products))),
          ]),
      if (address.isNotEmpty)
        Text(address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: directionOf(address),
            style: textRegular.copyWith(
                fontSize: 13,
                height: 1.7,
                color: LavkooLook.of(context).palette.mutedText)),
    ]);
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
  const ShopFact({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 17, color: palette.mutedText),
      const SizedBox(width: 5),
      Flexible(
        child: Text(label,
            style: textMedium.copyWith(
                fontSize: 13, height: 1.4, color: palette.text)),
      ),
    ]);
  }
}
