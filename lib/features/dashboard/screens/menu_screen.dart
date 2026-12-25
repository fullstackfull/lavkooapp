import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import '../../../localization/language_constrants.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/theme_toggle.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:provider/provider.dart';

/// What is written on the menu's ground: ivory on the brand's green, whichever way round a look has
/// its primary.
Color get _ink => WornLook.look.isDark
    ? WornLook.palette.text
    : WornLook.palette.onPrimary;

class MenuScreen extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  const MenuScreen({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color menuBgColor = isDark
        ? Theme.of(context).scaffoldBackgroundColor
        : Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: menuBgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User profile header
              Consumer<AuthController>(
                builder: (context, authController, _) {
                  final isLoggedIn = authController.isLoggedIn();
                  return Consumer<ProfileController>(
                    builder: (context, profileController, _) {
                      final hasUser =
                          isLoggedIn && profileController.userInfoModel != null;

                      // استخدام getTranslated للاسم الافتراضي
                      final name = hasUser
                          ? '${profileController.userInfoModel?.fName} ${profileController.userInfoModel?.lName}'
                          : getTranslated('shoppe_user', context)!;

                      final email = hasUser
                          ? profileController.userInfoModel?.email
                          : getTranslated('welcome_to_shoppe', context);

                      final showProfileImage = hasUser &&
                          profileController.userInfoModel?.imageFullUrl?.path !=
                              null &&
                          profileController.userInfoModel!.imageFullUrl!.path!
                              .trim()
                              .isNotEmpty;

                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: _ink.withValues(alpha: .24),
                            backgroundImage: showProfileImage
                                ? NetworkImage(profileController
                                .userInfoModel!.imageFullUrl!.path!)
                                : null,
                            child: !showProfileImage
                                ? Icon(Icons.person,
                                color: _ink, size: 30)
                                : null,
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 2,
                                  style: TextStyle(
                                    color: _ink,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    fontFamily: WornLook.family,
                                  ),
                                ),
                                Text(
                                  email ?? '',
                                  style: TextStyle(
                                    color: _ink.withValues(alpha: .7),
                                    fontSize: 11,
                                    fontFamily: WornLook.family,
                                  ),
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 20),

              // Menu items
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMenuItem(
                        Icons.home_outlined,
                        getTranslated("home", context)!,
                        selectedIndex == 0,
                            () {
                          onItemSelected(0);
                          ZoomDrawer.of(context)?.close();
                        },
                      ),
                      _buildMenuItem(
                        Icons.grid_view_outlined,
                        getTranslated("categories", context)!, // تم التعديل
                        selectedIndex == 1,
                            () {
                          onItemSelected(1);
                          ZoomDrawer.of(context)?.close();
                        },
                      ),
                      _buildMenuItem(
                        Icons.local_offer_outlined,
                        getTranslated("offers_discounts", context)!, // تم التعديل
                        false,
                            () {
                          ZoomDrawer.of(context)?.close();
                          RouterHelper.getOfferProductListScreenRoute(
                              action: RouteAction.push);
                        },
                      ),
                      _buildMenuItem(
                        Icons.chat_bubble_outline,
                        getTranslated("messages_contact", context)!, // تم التعديل
                        false,
                            () {
                          ZoomDrawer.of(context)?.close();
                          RouterHelper.getInboxScreenRoute(
                              action: RouteAction.push);
                        },
                      ),
                      _buildMenuItem(
                        Icons.shopping_cart_outlined,
                        getTranslated("shopping_cart", context)!, // تم التعديل
                        selectedIndex == 3,
                            () {
                          onItemSelected(3);
                          ZoomDrawer.of(context)?.close();
                        },
                      ),
                      _buildMenuItem(
                        Icons.receipt_long_outlined,
                        getTranslated("my_orders", context)!, // تم التعديل
                        false,
                            () {
                          ZoomDrawer.of(context)?.close();
                          RouterHelper.getOrderScreenRoute(action: RouteAction.push);
                        },
                      ),
                      _buildMenuItem(
                        Icons.favorite_outline,
                        getTranslated("wishlist", context)!, // تم التعديل
                        false,
                            () {
                          ZoomDrawer.of(context)?.close();
                          RouterHelper.getWishListRoute(action: RouteAction.push);
                        },
                      ),
                      // This menu is where everything the bottom bar no longer
                      // carries has to live.
                      _buildMenuItem(
                        Icons.person_outline_rounded,
                        getTranslated("my_account", context)!,
                        false,
                            () {
                          ZoomDrawer.of(context)?.close();
                          RouterHelper.getMoreRoute(action: RouteAction.push);
                        },
                      ),
                      //const SizedBox(height: 10),

                      // Theme Switcher Widget with Ripple Animation
                      ThemeToggle(
                          builder: (isDark, toggle) => _buildMenuItem(
                            isDark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            getTranslated(
                                isDark ? 'light_mode' : 'dark_mode', context)!,
                            false,
                            toggle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Logout/Login action
              Consumer<AuthController>(
                builder: (context, authController, _) {
                  final isLoggedIn = authController.isLoggedIn();
                  return InkWell(
                    onTap: () {
                      if (isLoggedIn) {
                        Provider.of<AuthController>(context, listen: false)
                            .logOut()
                            .then((condition) {
                          if (context.mounted) {
                            Provider.of<CartController>(context, listen: false)
                                .resetCartList();
                            Provider.of<AddressController>(context,
                                listen: false)
                                .resetAddressList();
                            Provider.of<AuthController>(context, listen: false)
                                .clearSharedData();
                            Provider.of<ProfileController>(context,
                                listen: false)
                                .clearProfileData();
                            Provider.of<AuthController>(context, listen: false)
                                .getGuestIdUrl();
                            Provider.of<OrderController>(context, listen: false)
                                .resetOrderList();
                            Provider.of<WishListController>(context,
                                listen: false)
                                .emptyWishList();
                            RouterHelper.getSplashRoute(
                                action: RouteAction.pushNamedAndRemoveUntil);
                          }
                        });
                      } else {
                        RouterHelper.getLoginRoute(action: RouteAction.push);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: isLoggedIn
                            ? Colors.redAccent.withOpacity(0.12)
                            : _ink,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isLoggedIn
                              ? Colors.redAccent.withOpacity(0.3)
                              : _ink,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isLoggedIn
                                  ? Colors.redAccent.withOpacity(0.15)
                                  : menuBgColor.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isLoggedIn ? Icons.logout : Icons.login,
                              color:
                              isLoggedIn ? Colors.redAccent : menuBgColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              // تم التعديل
                              isLoggedIn ? getTranslated('logout', context)! : getTranslated('login', context)!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isLoggedIn
                                    ? Colors.redAccent
                                    : menuBgColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                fontFamily: WornLook.family,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: isLoggedIn
                                ? Colors.redAccent.withOpacity(0.7)
                                : menuBgColor.withOpacity(0.7),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
      IconData icon,
      String title,
      bool isActive,
      VoidCallback onTap, {
        Color? tint,
      }) {
    final color = tint ?? _ink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? _ink.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(
              icon,
              color:
              isActive ? WornLook.palette.accent : color.withValues(alpha: 0.8),
              size: 22,
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  fontSize: 16,
                  fontFamily: WornLook.family,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}