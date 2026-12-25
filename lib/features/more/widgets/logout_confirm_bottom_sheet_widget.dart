import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

class LogoutCustomBottomSheetWidget extends StatelessWidget {
  const LogoutCustomBottomSheetWidget({super.key});

  void _signOut(BuildContext context) {
    Provider.of<AuthController>(context, listen: false)
        .logOut()
        .then((condition) {
      if (context.mounted) {
        Navigator.pop(context);
        Provider.of<CartController>(context, listen: false).resetCartList();
        Provider.of<AddressController>(context, listen: false)
            .resetAddressList();
        Provider.of<AuthController>(context, listen: false).clearSharedData();
        Provider.of<ProfileController>(context, listen: false)
            .clearProfileData();
        Provider.of<AuthController>(context, listen: false).getGuestIdUrl();
        Provider.of<OrderController>(context, listen: false).resetOrderList();
        Provider.of<WishListController>(context, listen: false).emptyWishList();
        HomePage.loadData(false);
        RouterHelper.getLoginRoute(
            action: RouteAction.push,
            isFromLogout: true,
            fromPage: '${RouterHelper.dashboardScreen}?page=more');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: Image.asset(Images.exitIcon),
      title: getTranslated('sign_out', context)!,
      note: getTranslated('want_to_sign_out', context),
      confirm: getTranslated('sign_out', context)!,
      onConfirm: () => _signOut(context),
    );
  }
}
