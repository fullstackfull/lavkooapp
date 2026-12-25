import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:provider/provider.dart';

class CouponList extends StatefulWidget {
  const CouponList({super.key});

  @override
  State<CouponList> createState() => _CouponListState();
}

class _CouponListState extends State<CouponList> {
  @override
  void initState() {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<CouponController>(context, listen: false)
          .getCouponList(context, 1);
      if (Provider.of<ProfileController>(context, listen: false)
              .userInfoModel ==
          null) {
        Provider.of<ProfileController>(context, listen: false)
            .getUserInfo(context);
      }
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.read<AuthController>().isLoggedIn();
    final coupons = context.watch<CouponController>().couponList;

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated('coupons', context)!,
      onRefresh: isSignedIn
          ? () async =>
              context.read<CouponController>().getCouponList(context, 1)
          : null,
      slivers: [
        if (!isSignedIn)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                fromPage: RouterHelper.couponListScreen,
                onLoginSuccess: () => RouterHelper.getCouponListScreenRoute(
                    action: RouteAction.pushReplacement)),
          )
        else if (coupons == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(height: 132))
        else if (coupons.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(
                isNoInternet: false,
                icon: Images.noCoupon,
                message: 'no_coupon_available'),
          )
        else
          SliverList.builder(
            itemCount: coupons.length,
            itemBuilder: (context, index) =>
                CouponItemWidget(coupons: coupons[index])
                    .animateListEntrance(index),
          ),
      ],
    );
  }
}
