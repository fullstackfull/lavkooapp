import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ShopInfoWidget extends StatefulWidget {
  final String sellerId;
  const ShopInfoWidget({super.key, required this.sellerId});

  @override
  State<ShopInfoWidget> createState() => _ShopInfoWidgetState();
}

class _ShopInfoWidgetState extends State<ShopInfoWidget> {
  @override
  void initState() {
    Provider.of<ShopController>(context, listen: false)
        .getSellerInfoProductDetails(widget.sellerId);
    super.initState();
  }

  @override
  Widget build(BuildContext context) =>
      Consumer<ShopController>(builder: (context, controller, _) {
        final info = controller.sellerInfoModelProductDetails;
        if (info == null) return const LavkooSkeleton(count: 1, height: 84);

        final shop = info.seller?.shop;
        final own = context.read<SplashController>().configModel?.inHouseShop;
        final isAway = ShopHelper.isVacationActive(context,
            startDate: shop?.vacationStartDate,
            endDate: shop?.vacationEndDate,
            vacationDurationType: shop?.vacationDurationType,
            vacationStatus: shop?.vacationStatus,
            isInHouseSeller: widget.sellerId == '0');
        final isShut = isAway || (shop?.temporaryClose ?? false);
        final average = double.tryParse('${info.avgRating ?? 0}') ?? 0;
        final reviews = info.totalReview ?? 0;
        final palette = LavkooLook.of(context).palette;

        return LavkooPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              InkWell(
                onTap: () => _visit(context),
                child: ShopFace(
                    size: 60,
                    isShut: isShut,
                    picture: info.seller != null
                        ? '${shop?.imageFullUrl?.path}'
                        : '${own?.imageFullUrl?.path}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => _visit(context),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(shop?.name ?? '${own?.name}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textBold.copyWith(
                                fontSize: 16,
                                height: 1.35,
                                color: palette.text)),
                        const SizedBox(height: 4),
                        if (isShut)
                          LavkooStatus(getTranslated('close_for_now', context)!,
                              tone: LavkooTone.bad)
                        else
                          Wrap(spacing: 14, runSpacing: 4, children: [
                            if (reviews > 0)
                              ShopFact(
                                  icon: Icons.star_rounded,
                                  isStar: true,
                                  label: [
                                    if (average > 0) average.toStringAsFixed(1),
                                    countedWords(
                                        context, reviews, 'ratings'),
                                  ].join(' · ')),
                            ShopFact(
                                icon: Icons.inventory_2_outlined,
                                label:
                                    countedWords(
                                        context, info.totalProduct ?? 0, 'items',
                                        written: NumberFormat.compact()
                                            .format(info.totalProduct ?? 0))),
                          ]),
                      ]),
                ),
              ),
              const SizedBox(width: 8),
              LavkooRoundButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: getTranslated('chat', context)!,
                  onTap: () => _talk(context, isAway)),
            ]),
            const SizedBox(height: 14),
            CustomButton(
                isBorder: true,
                buttonText: getTranslated('visit_store', context),
                onTap: () => _visit(context)),
          ]),
        );
      });

  void _visit(BuildContext context) {
    final seller =
        context.read<ShopController>().sellerInfoModelProductDetails?.seller;
    final shop = seller?.shop;
    if (seller != null) {
      RouterHelper.getTopSellerRoute(
          action: RouteAction.push,
          slug: shop?.slug,
          sellerId: seller.id,
          temporaryClose: shop?.temporaryClose ?? false,
          vacationStatus: shop?.vacationStatus ?? false,
          vacationEndDate: shop?.vacationEndDate,
          vacationStartDate: shop?.vacationStartDate,
          vacationDurationType: shop?.vacationDurationType,
          name: shop?.name,
          banner: shop?.bannerFullUrl?.path,
          image: shop?.imageFullUrl?.path);
      return;
    }
    final config = context.read<SplashController>().configModel;
    RouterHelper.getTopSellerRoute(
        action: RouteAction.push,
        slug: config?.inHouseShop?.slug,
        sellerId: 0,
        temporaryClose: config?.inhouseTemporaryClose?.status ?? false,
        vacationStatus: config?.inhouseVacationAdd?.status,
        vacationEndDate: config?.inhouseVacationAdd?.vacationEndDate,
        vacationStartDate: config?.inhouseVacationAdd?.vacationStartDate,
        vacationDurationType: config?.inhouseVacationAdd?.vacationDurationType,
        name: config?.inHouseShop?.name,
        banner: config?.inHouseShop?.bannerFullUrl?.path,
        image: config?.inHouseShop?.imageFullUrl?.path);
  }

  void _talk(BuildContext context, bool isAway) {
    final seller =
        context.read<ShopController>().sellerInfoModelProductDetails?.seller;
    if (!context.read<AuthController>().isLoggedIn()) {
      showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => NotLoggedInBottomSheetWidget(
              fromPage: RouterHelper.productDetailsScreen));
      return;
    }
    if (seller?.shop?.temporaryClose ?? false) {
      showCustomSnackBarWidget(
          getTranslated('this_shop_is_close_now', context), context,
          snackBarType: SnackBarType.error);
      return;
    }
    context.read<ChatController>().setUserTypeIndex(context, 1);
    final config = context.read<SplashController>().configModel;
    RouterHelper.getChatScreenRoute(
        action: RouteAction.push,
        id: seller == null ? 0 : seller.id,
        name:
            (seller == null ? config?.inHouseShop?.name : seller.shop?.name) ??
                '',
        userType: 1,
        image: seller == null
            ? '${config?.inHouseShop?.imageFullUrl?.path}'
            : seller.shop?.imageFullUrl?.path ?? '',
        isShopOnVacation: isAway,
        isShopTemporaryClosed: seller == null
            ? config?.inhouseTemporaryClose?.status ?? false
            : seller.shop?.temporaryClose ?? false);
  }
}
