import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/more/widgets/square_item_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';

/// What the customer has here: money, points, orders, a cart, a list of wishes. Two in a row, three where there is room for it.
class MoreHorizontalSection extends StatelessWidget {
  const MoreHorizontalSection({super.key});

  @override
  Widget build(BuildContext context) {
    final config = context.watch<SplashController>().configModel;
    final profile = context.watch<ProfileController>();
    final isSignedIn = context.watch<AuthController>().isLoggedIn();
    final wishes =
        context.watch<WishListController>().wishList?.length ?? 0;

    final doors = [
      if (isSignedIn && config?.walletStatus == 1)
        SquareButtonWidget(
            image: Images.wallet,
            title: getTranslated('wallet', context),
            count: 1,
            hasCount: false,
            isWallet: true,
            balance: profile.balance,
            onTap: () => RouterHelper.getWalletRoute(
                action: RouteAction.push, isBackButtonExist: true)),
      if (isSignedIn && config?.loyaltyPointStatus == 1)
        SquareButtonWidget(
            image: Images.loyaltyPoint,
            title: getTranslated('loyalty_point', context),
            count: 1,
            hasCount: false,
            isWallet: true,
            isLoyalty: true,
            balance: profile.loyaltyPoint,
            onTap: () =>
                RouterHelper.getLoyaltyPointScreenRoute(action: RouteAction.push)),
      if (isSignedIn)
        SquareButtonWidget(
            image: Images.shoppingImage,
            title: getTranslated('orders', context),
            count: 1,
            hasCount: false,
            isWallet: true,
            isLoyalty: true,
            balance: profile.userInfoModel?.totalOrder ?? 0,
            onTap: () =>
                RouterHelper.getOrderScreenRoute(isBackButtonExist: true)),
      SquareButtonWidget(
          image: Images.wishlist,
          title: getTranslated('wishlist', context),
          count: wishes,
          hasCount: isSignedIn && wishes > 0,
          onTap: () => RouterHelper.getWishListRoute(action: RouteAction.push)),
      SquareButtonWidget(
          image: Images.cartImage,
          title: getTranslated('cart', context),
          count: context.watch<CartController>().cartList.length,
          hasCount: true,
          onTap: () =>
              RouterHelper.getCartScreenRoute(action: RouteAction.push)),
      SquareButtonWidget(
          image: Images.offerIcon,
          title: getTranslated('offers', context),
          count: 0,
          hasCount: false,
          onTap: () => RouterHelper.getOfferProductListScreenRoute(
              action: RouteAction.push)),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(builder: (context, room) {
        // Three stand side by side where each keeps room for its words, at the size the reader set them.
        final perRow = room.maxWidth / MediaQuery.textScalerOf(context).scale(1) >
                (doors.length == 3 ? 320 : 480)
            ? 3
            : 2;

        return Column(children: [
          for (var at = 0; at < doors.length; at += perRow)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = at; i < at + perRow; i++) ...[
                      if (i > at) const SizedBox(width: 12),
                      Expanded(
                          child: i < doors.length
                              ? doors[i]
                              : const SizedBox.shrink()),
                    ],
                  ],
                ),
              ),
            ),
        ]);
      }),
    );
  }
}
