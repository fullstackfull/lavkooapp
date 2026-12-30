import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// Nothing of the account that was left stays on the phone: neither what was kept nor what was already read.
void forgetTheCustomer(BuildContext context) {
  final auth = context.read<AuthController>();

  context.read<CartController>().resetCartList();
  context.read<AddressController>().resetAddressList();
  auth.clearSharedData();
  context.read<ProfileController>().clearProfileData();
  auth.getGuestIdUrl();
  context.read<OrderController>().resetOrderList();
  context.read<WishListController>().emptyWishList();
  context.read<NotificationController>().forget();
  context.read<ChatController>().forget();
  context.read<SupportTicketController>().forget();
  context.read<WalletController>().forget();
  context.read<LoyaltyPointController>().forget();
  context.read<CouponController>().forget();
  context.read<CompareController>().forget();
  context.read<RestockController>().emptyReStockData();
  context.read<ProductController?>()?.forget();
  HomePage.loadData(false);
}

class LogoutCustomBottomSheetWidget extends StatelessWidget {
  const LogoutCustomBottomSheetWidget({super.key});

  void _signOut(BuildContext context) {
    Provider.of<AuthController>(context, listen: false)
        .logOut()
        .then((condition) {
      if (context.mounted) {
        Navigator.pop(context);
        forgetTheCustomer(context);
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
      scene: LavkooScene.door,
      title: getTranslated('sign_out', context)!,
      note: getTranslated('want_to_sign_out', context),
      confirm: getTranslated('sign_out', context)!,
      onConfirm: () => _signOut(context),
    );
  }
}
