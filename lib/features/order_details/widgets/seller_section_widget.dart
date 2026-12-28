import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

/// Whose shelf the things of an order stand on: the way into the shop, and to a word with it.
class SellerSectionWidget extends StatelessWidget {
  final OrderDetailsController? order;
  const SellerSectionWidget({super.key, this.order});

  @override
  Widget build(BuildContext context) {
    bool isVacationActive = false;

    if (order?.orderDetails != null && order!.orderDetails![0].seller != null) {
      isVacationActive = ShopHelper.isVacationActive(context,
          startDate: order!.orderDetails![0].seller?.shop?.vacationStartDate,
          endDate: order!.orderDetails![0].seller?.shop?.vacationEndDate,
          vacationDurationType:
              order!.orderDetails![0].seller?.shop?.vacationDurationType,
          vacationStatus: order!.orderDetails![0].seller?.shop?.vacationStatus,
          isInHouseSeller: order!.orderDetails![0].order?.sellerIs == 'admin');
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 10, 6),
      child: Row(children: [
        Expanded(
          child: OrderSellerInfoWidget(
              orderDetails: order?.orderDetails?.firstOrNull),
        ),
        LavkooRoundButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: getTranslated('chat', context)!,
          onTap: () => _talk(context, isVacationActive),
        ),
      ]),
    );
  }

  void _talk(BuildContext context, bool isVacationActive) {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<ChatController>(context, listen: false)
          .setUserTypeIndex(context, 1);
      if ((order!.orderDetails![0].seller != null &&
          ((order!.orderDetails![0].seller?.shop?.temporaryClose ?? false)))) {
        showCustomSnackBarWidget(
            getTranslated("this_shop_is_close_now", context), context,
            snackBarType: SnackBarType.error);
      } else if (order!.orderDetails![0].seller != null) {
        RouterHelper.getChatScreenRoute(
          action: RouteAction.push,
          id: order!.orderDetails![0].order?.sellerIs == 'admin'
              ? 0
              : order!.orderDetails![0].seller!.id,
          name: order!.orderDetails![0].order?.sellerIs == 'admin'
              ? "${Provider.of<SplashController>(context, listen: false).configModel?.inHouseShop?.name}"
              : order!.orderDetails![0].seller!.shop!.name,
          image: order!.orderDetails![0].order?.sellerIs == 'admin'
              ? "${Provider.of<SplashController>(context, listen: false).configModel?.inHouseShop?.imageFullUrl?.path}"
              : order!.orderDetails![0].seller?.shop?.imageFullUrl?.path,
          isShopOnVacation: isVacationActive,
          isShopTemporaryClosed:
              order!.orderDetails![0].seller?.shop?.temporaryClose ?? false,
        );
      } else {
        showCustomSnackBarWidget(
            getTranslated('seller_not_available', context), Get.context!,
            snackBarType: SnackBarType.error);
      }
    } else {
      showModalBottomSheet(
          backgroundColor: Colors.transparent,
          context: context,
          builder: (_) => const NotLoggedInBottomSheetWidget());
    }
  }
}

class OrderSellerInfoWidget extends StatelessWidget {
  final OrderDetailsModel? orderDetails;

  const OrderSellerInfoWidget({
    super.key,
    required this.orderDetails,
  });

  @override
  Widget build(BuildContext context) {
    if (orderDetails == null) {
      return const SizedBox();
    }

    final bool isAdmin = orderDetails?.order?.sellerIs == 'admin';

    final picture = isAdmin
        ? context
            .read<SplashController>()
            .configModel
            ?.inHouseShop
            ?.imageFullUrl
            ?.path
        : orderDetails?.seller?.shop?.imageFullUrl?.path;
    final String sellerName = isAdmin
        ? Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.inHouseShop
                ?.name ??
            ''
        : orderDetails?.seller?.shop?.name ??
            getTranslated('seller_not_available', context) ??
            '';

    return LavkooPress(
      onTap: () {
        final seller = orderDetails?.seller;
        final isAdmin = orderDetails?.order?.sellerIs == 'admin';

        if (seller != null && !isAdmin) {
          RouterHelper.getTopSellerRoute(
            action: RouteAction.push,
            slug: seller.shop?.slug,
            sellerId: seller.id,
            temporaryClose: seller.shop?.temporaryClose ?? false,
            vacationStatus: seller.shop?.vacationStatus ?? false,
            vacationEndDate: seller.shop?.vacationEndDate,
            vacationStartDate: seller.shop?.vacationStartDate,
            vacationDurationType: seller.shop?.vacationDurationType,
            name: seller.shop?.name,
            banner: seller.shop?.bannerFullUrl?.path,
            image: seller.shop?.imageFullUrl?.path,
          );
        } else {
          final splash = context.read<SplashController>();
          RouterHelper.getTopSellerRoute(
            action: RouteAction.push,
            slug: splash.configModel?.inHouseShop?.slug,
            sellerId: 0,
            temporaryClose:
                splash.configModel?.inhouseTemporaryClose?.status ?? false,
            vacationStatus: splash.configModel?.inhouseVacationAdd?.status,
            vacationEndDate:
                splash.configModel?.inhouseVacationAdd?.vacationEndDate,
            vacationStartDate:
                splash.configModel?.inhouseVacationAdd?.vacationStartDate,
            vacationDurationType:
                splash.configModel?.inhouseVacationAdd?.vacationDurationType,
            name: splash.configModel?.inHouseShop?.name,
            banner: splash.configModel?.inHouseShop?.bannerFullUrl?.path,
            image: splash.configModel?.inHouseShop?.imageFullUrl?.path,
          );
        }
      },
      child: Row(children: [
        LavkooMedal(
          size: 52,
          child: LavkooPictureOrLetter(name: sellerName, picture: picture),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(sellerName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tajawalHeavy.copyWith(
                  fontSize: 17,
                  height: 1.35,
                  color: LavkooLook.of(context).palette.text)),
        ),
        const SizedBox(width: 4),
        Icon(forwardChevron(context),
            size: 18, color: LavkooLook.of(context).palette.mutedText),
      ]),
    );
  }
}
