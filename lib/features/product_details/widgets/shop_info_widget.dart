import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart'
    show forwardChevron;
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/seller_info_model.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// The shop that sells a product: the pane leads to it, and under its name are the ways to talk to
/// it.
class ShopInfoWidget extends StatefulWidget {
  const ShopInfoWidget({super.key, required this.sellerId});

  /// The slug the shop is asked for by.
  final String sellerId;

  @override
  State<ShopInfoWidget> createState() => _ShopInfoWidgetState();
}

class _ShopInfoWidgetState extends State<ShopInfoWidget> {
  @override
  void initState() {
    super.initState();
    context.read<ShopController>().getSellerInfoProductDetails(widget.sellerId);
  }

  ConfigModel? get _config => context.read<SplashController>().configModel;

  static SellerInfoModel? _answer(BuildContext context) =>
      context.read<ShopController>().sellerInfoModelProductDetails;

  @override
  Widget build(BuildContext context) {
    final info = context.watch<ShopController>().sellerInfoModelProductDetails;
    if (info == null) return const _Bones();

    // The platform's own shop has nobody else behind it.
    final isOfThePlatform = info.seller == null;
    final shop = info.seller?.shop;
    final own = _config?.inHouseShop;
    final isAway = ShopHelper.isVacationActive(context,
        startDate: shop?.vacationStartDate,
        endDate: shop?.vacationEndDate,
        vacationDurationType: shop?.vacationDurationType,
        vacationStatus: shop?.vacationStatus,
        isInHouseSeller: isOfThePlatform);
    final phone = isOfThePlatform
        ? _config?.companyPhone
        : info.seller?.phone ?? shop?.contact;

    return LavkooPane(
      margin: const EdgeInsets.fromLTRB(16, 32, 16, 0),
      padding: const EdgeInsets.all(16),
      label: getTranslated('visit_store', context),
      onTap: _visit,
      child: Column(children: [
        _Who(
          name: shop?.name ?? own?.name ?? '',
          mark: (isOfThePlatform ? own?.imageFullUrl : shop?.imageFullUrl)
                  ?.path ??
              '',
          isShut: isAway || (shop?.temporaryClose ?? false),
          info: info,
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: _way(
                'chat', Icons.chat_bubble_outline_rounded, () => _talk(isAway)),
          ),
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(width: 10),
            Expanded(
              child: _way('marketing_channel_whatsapp',
                  Icons.phone_in_talk_outlined, () => _callOnWhatsApp(phone),
                  isReadAs: 'contact_via_whatsapp'),
            ),
          ],
        ]),
      ]),
    );
  }

  Widget _way(String words, IconData icon, VoidCallback onTap,
          {String? isReadAs}) =>
      LavkooButton(
        look: LavkooLook.of(context),
        label: getTranslated(words, context) ?? '',
        stageLabel: isReadAs == null ? null : getTranslated(isReadAs, context),
        icon: Icon(icon),
        isQuiet: true,
        height: 46,
        fontSize: 14,
        onTap: onTap,
      );

  void _visit() {
    final seller = _answer(context)?.seller;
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

    final config = _config;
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

  void _talk(bool isAway) {
    final seller = _answer(context)?.seller;
    if (!context.read<AuthController>().isLoggedIn()) {
      showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => const NotLoggedInBottomSheetWidget(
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
    final config = _config;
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

  Future<void> _callOnWhatsApp(String phone) async {
    final number = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final address = Uri.parse('https://wa.me/$number');
    if (await canLaunchUrl(address)) {
      await launchUrl(address, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      showCustomSnackBarWidget(
          getTranslated('could_not_launch_whatsapp', context), context,
          snackBarType: SnackBarType.error);
    }
  }
}

/// The mark of a shop, its name, and what is known of it.
class _Who extends StatelessWidget {
  const _Who(
      {required this.name,
      required this.mark,
      required this.isShut,
      required this.info});

  final String name;
  final String mark;
  final bool isShut;
  final SellerInfoModel info;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final average = double.tryParse('${info.avgRating ?? 0}') ?? 0;
    final reviews = info.totalReview ?? 0;

    return Row(children: [
      ShopFace(size: 72, picture: mark, name: name, isShut: isShut),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: directionOf(name),
              textAlign: beginningOf(context),
              style: textBold.copyWith(
                  fontSize: 17, height: 1.35, color: palette.text)),
          const SizedBox(height: 6),
          if (isShut)
            LavkooStatus(getTranslated('close_for_now', context) ?? '',
                tone: LavkooTone.bad)
          else
            Wrap(spacing: 14, runSpacing: 4, children: [
              if (reviews > 0)
                ShopFact(
                    icon: Icons.star_rounded,
                    isStar: true,
                    label: [
                      if (average > 0) average.toStringAsFixed(1),
                      countedWords(context, reviews, 'ratings'),
                    ].join(' · ')),
              if (info.totalProduct case final products? when products > 0)
                ShopFact(
                    icon: Icons.inventory_2_outlined,
                    label: countedWords(context, products, 'items',
                        written: NumberFormat.compact().format(products))),
            ]),
        ]),
      ),
      Icon(forwardChevron(context), size: 24, color: palette.mutedText),
    ]);
  }
}

class _Bones extends StatelessWidget {
  const _Bones();

  @override
  Widget build(BuildContext context) => const LavkooBones(
        child: Padding(
          padding: EdgeInsets.fromLTRB(32, 48, 32, 16),
          child: Row(children: [
            LavkooBone(width: 60, height: 72, outline: NicheOutline(foot: 12)),
            SizedBox(width: 18),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LavkooBone(width: 150, height: 20),
              SizedBox(height: 12),
              LavkooBone(width: 104, height: 16),
            ]),
          ]),
        ),
      );
}
