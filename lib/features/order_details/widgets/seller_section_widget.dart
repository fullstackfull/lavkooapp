import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

/// Whose shelf the things of an order stand on: the way into the shop, and to a word with it.
class SellerSectionWidget extends StatelessWidget {
  const SellerSectionWidget({super.key, required this.line});

  /// Any line of the order: what one order holds comes from one shop.
  final OrderDetailsModel line;

  bool get _isOfTheHouse => line.order?.sellerIs == 'admin';

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 10, 6),
        child: Row(children: [
          Expanded(child: OrderSellerInfoWidget(orderDetails: line)),
          LavkooRoundButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: getTranslated('chat', context)!,
            onTap: () => _talk(context),
          ),
        ]),
      );

  void _talk(BuildContext context) {
    if (!context.read<AuthController>().isLoggedIn()) {
      showModalBottomSheet(
          backgroundColor: Colors.transparent,
          context: context,
          builder: (_) => const NotLoggedInBottomSheetWidget());
      return;
    }

    context.read<ChatController>().setUserTypeIndex(context, 1);
    final seller = line.seller;
    final shop = seller?.shop;
    if (seller == null || (shop?.temporaryClose ?? false)) {
      showCustomSnackBarWidget(
          getTranslated(
              seller == null
                  ? 'seller_not_available'
                  : 'this_shop_is_close_now',
              context),
          context,
          snackBarType: SnackBarType.error);
      return;
    }

    final house = context.read<SplashController>().configModel?.inHouseShop;
    RouterHelper.getChatScreenRoute(
      action: RouteAction.push,
      id: _isOfTheHouse ? 0 : seller.id,
      name: _isOfTheHouse ? house?.name : shop?.name,
      image:
          _isOfTheHouse ? house?.imageFullUrl?.path : shop?.imageFullUrl?.path,
      userType: 1,
      isShopOnVacation: ShopHelper.isVacationActive(context,
          startDate: shop?.vacationStartDate,
          endDate: shop?.vacationEndDate,
          vacationDurationType: shop?.vacationDurationType,
          vacationStatus: shop?.vacationStatus,
          isInHouseSeller: _isOfTheHouse),
    );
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
              maxLines: hasLargeLetters(context) ? 4 : 2,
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
