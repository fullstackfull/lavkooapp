import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/more/widgets/logout_confirm_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/more/widgets/more_horizontal_section_widget.dart';
import 'package:syriapharmacy/features/more/widgets/profile_info_section_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/theme_toggle.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  @override
  void initState() {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<ProfileController>(context, listen: false)
          .getUserInfo(context);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.watch<AuthController>().isLoggedIn();
    final splash = context.watch<SplashController>();
    final config = splash.configModel;
    final hasInbox = config?.businessMode != 'single';
    final businessPages = splash.businessPages;

    LavkooRow row(IconData icon, String key, VoidCallback open,
            {Widget? trailing, bool isDanger = false}) =>
        LavkooRow(
            icon: icon,
            title: getTranslated(key, context)!,
            trailing: trailing,
            isDanger: isDanger,
            onTap: open);

    // A page of the shop's own, where the shop wrote it.
    List<LavkooRow> shopPage(IconData icon, String key, String slug) {
      final page = _pageOf(slug, splash.defaultBusinessPages);
      return [
        if (page != null)
          row(icon, key, () => RouterHelper.getHtmlViewRoute(page: page)),
      ];
    }

    final parts = <Widget>[
      const ProfileInfoSectionWidget(),
      const MoreHorizontalSection(),
      LavkooRows(title: getTranslated('shop', context), children: [
        row(
            Icons.grid_view_rounded,
            'CATEGORY',
            () =>
                RouterHelper.getCategoryScreenRoute(action: RouteAction.push)),
        row(
            Icons.local_offer_outlined,
            'offers',
            () => RouterHelper.getOfferProductListScreenRoute(
                action: RouteAction.push)),
        row(Icons.confirmation_number_outlined, 'coupons',
            () => RouterHelper.getCouponListScreenRoute()),
        if (isSignedIn && config?.refEarningStatus == '1')
          row(Icons.card_giftcard_rounded, 'refer_and_earn',
              () => RouterHelper.getReferAndEarnRoute(action: RouteAction.push),
              trailing: LavkooTally((context
                          .watch<ProfileController>()
                          .userInfoModel
                          ?.referCount ??
                      0)
                  .toInt())),
        if (isSignedIn)
          row(Icons.inventory_2_outlined, 'restock_requests',
              () => RouterHelper.getRestockListRoute(action: RouteAction.push)),
        if (config?.activeTheme != 'default' && isSignedIn)
          row(Icons.compare_arrows_rounded, 'compare_products',
              () => RouterHelper.getCompareProductScreenRoute()),
        if (config?.blogUrl?.isNotEmpty ?? false)
          row(
              Icons.article_outlined,
              'blog',
              () => RouterHelper.getBlogScreenRoute(
                  action: RouteAction.push, url: config?.blogUrl ?? '')),
        if (isSignedIn && (config?.offers('wholesale_prices') ?? false))
          row(Icons.price_change_outlined, 'prices_for_businesses',
              () => RouterHelper.getWholesaleRoute(action: RouteAction.push)),
        row(
            Icons.storefront_outlined,
            'becomeMerchant',
            () =>
                RouterHelper.getBecomeMerchantRoute(action: RouteAction.push)),
      ]),
      LavkooRows(title: getTranslated('help_and_support', context), children: [
        if (hasInbox)
          row(Icons.forum_outlined, 'inbox',
              () => RouterHelper.getInboxScreenRoute(action: RouteAction.push)),
        row(Icons.support_agent_rounded, 'support_ticket',
            () => RouterHelper.getSupportTicketRoute(action: RouteAction.push)),
        row(Icons.call_outlined, 'contact_us',
            () => RouterHelper.getContactUsScreenRoute()),
        row(Icons.help_outline_rounded, 'faq',
            () => RouterHelper.getFaqRoute(action: RouteAction.push)),
      ]),
      LavkooFold(
        title: getTranslated('about_the_shop', context)!,
        child: Column(children: [
          ...shopPage(Icons.info_outline_rounded, 'about_us', 'about-us'),
          ...shopPage(
              Icons.gavel_rounded, 'terms_condition', 'terms-and-conditions'),
          ...shopPage(
              Icons.shield_outlined, 'privacy_policy', 'privacy-policy'),
          ...shopPage(Icons.currency_exchange_rounded, 'refund_policy',
              'refund-policy'),
          ...shopPage(Icons.assignment_return_outlined, 'return_policy',
              'return-policy'),
          ...shopPage(Icons.event_busy_outlined, 'cancellation_policy',
              'cancellation-policy'),
          ...shopPage(Icons.local_shipping_outlined, 'shipping_policy',
              'shipping-policy'),
          // The pages the shop added itself carry the names it gave them.
          for (final page in businessPages ?? const <BusinessPageModel>[])
            LavkooRow(
                icon: Icons.article_outlined,
                title: page.title ?? '',
                onTap: () => RouterHelper.getHtmlViewRoute(page: page)),
        ]),
      ),
      if (isSignedIn)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(children: [
            row(
                Icons.logout_rounded,
                'sign_out',
                () => showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    context: context,
                    builder: (_) => const LogoutCustomBottomSheetWidget())),
            row(
                Icons.person_remove_outlined,
                'delete_account',
                () => showModalBottomSheet(
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    context: context,
                    builder: (_) => DeleteAccountBottomSheet(
                        customerId: context.read<ProfileController>().userID)),
                isDanger: true),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          '${getTranslated('version', context)} ${AppConstants.appVersion}',
          textAlign: TextAlign.center,
          style: textRegular.copyWith(
              fontSize: 14, color: LavkooLook.of(context).palette.mutedText),
        ),
      ),
    ];

    return LavkooPage(
      title: getTranslated('my_account', context)!,
      screen: 'shop-account',
      // The bar of the app floats over the end of the page.
      foot: 90,
      hasBack: Navigator.canPop(context),
      actions: [
        ThemeToggle(
          builder: (isDark, toggle) => LavkooRoundButton(
              icon:
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              label:
                  getTranslated(isDark ? 'light_mode' : 'dark_mode', context)!,
              onTap: toggle),
        ),
        LavkooRoundButton(
            icon: Icons.forum_outlined,
            label: getTranslated('inbox', context)!,
            onTap: () =>
                RouterHelper.getInboxScreenRoute(action: RouteAction.push)),
      ],
      slivers: [
        SliverList.list(children: parts),
      ],
    );
  }

  static BusinessPageModel? _pageOf(
          String slug, List<BusinessPageModel>? pages) =>
      pages?.where((page) => page.slug == slug).lastOrNull;
}
