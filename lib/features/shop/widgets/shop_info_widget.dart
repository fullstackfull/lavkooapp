import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:provider/provider.dart';

/// Who the shop is: its cover, its mark, and what is known of it.
class ShopInfoWidget extends StatelessWidget {
  final bool vacationIsOn;
  final bool temporaryClose;
  final int? sellerId;
  final int? totalReview;
  final int? totalProduct;
  final String? rating;
  final String banner;
  final String shopImage;
  const ShopInfoWidget(
      {super.key,
      required this.vacationIsOn,
      required this.sellerId,
      required this.banner,
      required this.shopImage,
      required this.temporaryClose,
      this.totalReview,
      this.totalProduct,
      this.rating});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final own = context.read<SplashController>().configModel?.inHouseShop;
    final isOwn = sellerId == 0 || sellerId == null;
    final info = context.watch<ShopController>().sellerInfoModel;
    final reviews = totalReview ?? info?.totalReview ?? 0;
    final products = totalProduct ?? info?.totalProduct ?? 0;
    final minimumOrder = info?.minimumOrderAmount ?? 0;
    final average =
        double.tryParse(rating ?? info?.avgRating?.toString() ?? '') ?? 0;
    const mark = 84.0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Stack(clipBehavior: Clip.none, children: [
          ClipRRect(
            borderRadius: look.cardCorners,
            child: AspectRatio(
              aspectRatio: 2.4,
              child: CustomImageWidget(
                  image: isOwn ? own?.bannerFullUrl?.path ?? '' : banner,
                  placeholder: Images.placeholder_3x1),
            ),
          ),
          PositionedDirectional(
            bottom: -mark / 2,
            start: 16,
            child: ShopFace(
                size: mark,
                isShut: temporaryClose || vacationIsOn,
                picture: isOwn ? own?.imageFullUrl?.path ?? '' : shopImage),
          ),
        ]),
      ),
      Padding(
        padding:
            const EdgeInsetsDirectional.fromSTEB(16 + 16 + mark + 12, 8, 20, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: mark / 2),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(spacing: 8, runSpacing: 6, children: [
              // Only the marketplace's own store is vouched for by the platform. An approved seller is one who may trade, not a verified one.
              if (isOwn)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_rounded, size: 17, color: palette.accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(getTranslated('official_store', context) ?? '',
                        style: textBold.copyWith(
                            fontSize: 13.5, color: palette.primary)),
                  ),
                ]),
              if (temporaryClose || vacationIsOn)
                LavkooStatus(
                    getTranslated(
                        temporaryClose ? 'temporary_closed' : 'close_for_now',
                        context)!,
                    tone: LavkooTone.bad),
            ]),
          ),
        ),
      ),
      if (info != null || rating != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Wrap(spacing: 18, runSpacing: 8, children: [
            // A rating with no reviews behind it is a number nobody gave, and a 0.0 star reads as a verdict the shop never earned: both stay
            // off the card.
            if (reviews > 0)
              ShopFact(
                  icon: Icons.star_rounded,
                  isStar: true,
                  label: [
                    if (average > 0) average.toStringAsFixed(1),
                    countedWords(context, reviews, 'ratings'),
                  ].join(' · ')),
            ShopFact(
                icon: Icons.inventory_2_outlined,
                label: countedWords(context, products, 'items')),
            if (minimumOrder > 0)
              ShopFact(
                  icon: Icons.shopping_basket_outlined,
                  label:
                      '${getTranslated('minimum_order', context)} \u2066${PriceConverter.convertPrice(context, minimumOrder)}\u2069'),
          ]),
        ),
    ]);
  }

  /// Opens the conversation with the shop, after a sign-in when there is none.
  static void talk(BuildContext context,
      {required int? sellerId,
      required String? slug,
      required String name,
      required String picture,
      required bool isClosed,
      required bool isAway,
      required VoidCallback onLoginSuccess}) {
    if (isClosed) {
      showCustomSnackBarWidget(
          getTranslated('this_shop_is_close_now', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    if (!context.read<AuthController>().isLoggedIn()) {
      showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => NotLoggedInBottomSheetWidget(
              fromPage: RouterHelper.topSellerScreen,
              onLoginSuccess: onLoginSuccess));
      return;
    }
    context.read<ChatController>().setUserTypeIndex(context, 1);
    RouterHelper.getChatScreenRoute(
        action: RouteAction.push,
        id: sellerId ?? 0,
        name: name,
        userType: 1,
        isShopOnVacation: isAway,
        image: sellerId == 0
            ? context
                    .read<SplashController>()
                    .configModel
                    ?.inHouseShop
                    ?.imageFullUrl
                    ?.path ??
                ''
            : picture);
  }
}
