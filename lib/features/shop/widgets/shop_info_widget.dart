import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';

/// Who the shop is: its front, and on the pavement before it what is known of it.
class ShopInfoWidget extends StatelessWidget {
  /// What the card on the door says while the shop is shut.
  final String? shut;
  final String name;
  final int? sellerId;
  final int? totalReview;
  final int? totalProduct;
  final String? rating;
  final String banner;
  final String shopImage;
  const ShopInfoWidget(
      {super.key,
      required this.name,
      required this.shut,
      required this.sellerId,
      required this.banner,
      required this.shopImage,
      this.totalReview,
      this.totalProduct,
      this.rating});

  @override
  Widget build(BuildContext context) {
    final own = context.read<SplashController>().configModel?.inHouseShop;
    final isOwn = sellerId == 0 || sellerId == null;
    final isKnown = context.watch<ShopController>().sellerInfoModel != null ||
        rating != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          LavkooPage.gutter, 2, LavkooPage.gutter, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ShopFront(
          name: name,
          cover: isOwn ? own?.bannerFullUrl?.path ?? '' : banner,
          mark: isOwn ? own?.imageFullUrl?.path ?? '' : shopImage,
          isOfficial: isOwn,
          shut: shut,
          window: 176,
          nameSize: 24,
          opens: true,
        ),
        LightOnTheFloor(height: 18, strength: shut == null ? 1 : 0),
        if (isKnown)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _facts(context),
          ),
      ]),
    );
  }

  Widget _facts(BuildContext context) {
    final info = context.watch<ShopController>().sellerInfoModel;
    final reviews = totalReview ?? info?.totalReview ?? 0;
    final minimumOrder = info?.minimumOrderAmount ?? 0;
    final average =
        double.tryParse(rating ?? info?.avgRating?.toString() ?? '') ?? 0;
    final opened = DateTime.tryParse(info?.seller?.shop?.createdAt ?? '');

    return Wrap(spacing: 18, runSpacing: 8, children: [
      // A rating with no reviews behind it is a number nobody gave, and a 0.0 star reads as a verdict the shop never earned: both stay off.
      if (reviews > 0) LavkooRated(average: average, reviews: reviews),
      ShopFact(
          icon: Icons.inventory_2_outlined,
          label: countedWords(
              context, totalProduct ?? info?.totalProduct ?? 0, 'items')),
      if (opened != null)
        ShopFact(
            icon: Icons.storefront_outlined,
            label: getTranslated('shop_since', context)!
                .replaceFirst('{month}', DateConverter.monthAndYearOf(opened))),
      if (minimumOrder > 0)
        ShopFact(
            icon: Icons.shopping_basket_outlined,
            label:
                '${getTranslated('minimum_order', context)} \u2066${PriceConverter.convertPrice(context, minimumOrder)}\u2069'),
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
