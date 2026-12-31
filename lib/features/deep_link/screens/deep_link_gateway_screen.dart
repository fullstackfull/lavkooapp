import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/data/services/deep_link_resolver.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/deep_link/deep_link_storefront_rule.dart';
import 'package:syriapharmacy/features/deep_link/widgets/link_to_another_market.dart';
import 'package:syriapharmacy/features/deep_link/shop_paths.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:url_launcher/url_launcher.dart';

/// The screen a shop link lands on before it knows which screen it is.
///
/// Every published path — /brand/…, /products, /track-order/…, /go/… — routes here rather than to
/// a guess. It asks the shop what the link means (which is also what counts a campaign tap), then
/// replaces itself with the answer. A link opened from outside always leaves the home screen
/// underneath it, so the first back press lands in the app rather than closing it.
class DeepLinkGatewayScreen extends StatefulWidget {
  /// The link as it arrived. A bare path is fine — the shop's own host is assumed.
  final String link;

  const DeepLinkGatewayScreen({super.key, required this.link});

  @override
  State<DeepLinkGatewayScreen> createState() => _DeepLinkGatewayScreenState();
}

class _DeepLinkGatewayScreenState extends State<DeepLinkGatewayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    final resolved =
        await di.sl<DeepLinkResolver>().resolve(Uri.parse(widget.link));

    if (!mounted) return;

    final BusinessPageModel? shopPage = await _pageTheShopWrote();
    if (!mounted) return;

    // The market the link named, and what this build does about it: stay where the customer is, ask
    // them, or follow the link's market (J-10). The move is made BEFORE the screen opens, so the
    // screen is built under the market the link was for and not under the one it replaced.
    await _enterTheLinksMarket(resolved);

    if (!mounted) return;

    // Opened from outside, this is the only page on the stack: home goes underneath so back does
    // not close the app. Opened from inside, the gateway simply steps aside for the answer.
    final replacesGateway = GoRouter.of(context).canPop();

    if (!replacesGateway) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    }

    // From here the gateway may already be gone; navigation goes through RouterHelper, which
    // routes from the navigator key rather than from this State's context.
    final action =
        replacesGateway ? RouteAction.pushReplacement : RouteAction.push;

    switch (resolved.target) {
      case 'home':
        if (replacesGateway) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      case 'product':
        RouterHelper.getProductDetailsRoute(
            slug: resolved.parameter, isNotification: true, action: action);
      case 'brand':
        _openBrand(resolved, action);
      case 'identity' when _personOf(resolved) != null:
        RouterHelper.getIdentityRoute(
            slug: _personOf(resolved)!, name: '', action: action);
      case 'product_list' || 'web' when _pageOf(resolved) != null:
        if (replacesGateway) Get.navigator?.pop();
        const ThemeActionResolver().go(Get.context!, _pageOf(resolved)!);
      case 'product_list':
        RouterHelper.getViewAllProductScreenRoute(
            productType: ProductType.allProduct, action: action);
      case 'web' when shopPage != null:
        RouterHelper.getHtmlViewRoute(page: shopPage, action: action);
      case 'order_tracking':
        _openOrderTracking(resolved, action);
      default:
        if (replacesGateway) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
        await _openInBrowser(resolved.webUrl ?? widget.link);
    }
  }

  /// The person or shop the shop's answer names. An address below their page, such as one list of theirs, is one the website shows.
  static String? _personOf(ResolvedDeepLink resolved) {
    final String slug = resolved.parameter ?? '';

    return slug.isEmpty || slug.contains('/') ? null : slug;
  }

  /// The page of the app [resolved] leads to, where it is not one of the shop's older words for it. What the address says by itself goes
  /// before a list of everything: `/products?name=…` asks for some of it.
  static ThemeAction? _pageOf(ResolvedDeepLink resolved) {
    final ThemeAction told = resolved.action;
    final Uri? address = Uri.tryParse(resolved.webUrl ?? told.url ?? '');
    final ThemeAction? said = address == null || !ShopPaths.isClaimed(address)
        ? null
        : ShopPaths.actionOf(address);
    final bool isOneOfAll = told.isNone || told.collection == 'all';
    final ThemeAction page =
        isOneOfAll || told.type == 'url' ? said ?? told : told;
    final bool needsItsNumber = const ['category', 'brand'].contains(page.type);

    return page.isNone ||
            page.type == 'url' ||
            (needsItsNumber && page.id == null) ||
            !const ThemeActionResolver().isNavigable(page)
        ? null
        : page;
  }

  /// Its terms, its story: the app has them from the shop as a list, and asks for it where the link comes before it does.
  Future<BusinessPageModel?> _pageTheShopWrote() async {
    final String? slug = ShopPaths.shopPageOf(Uri.parse(widget.link));
    final SplashController? shop =
        Provider.of<SplashController?>(context, listen: false);
    if (slug == null || shop == null) return null;

    BusinessPageModel? held() => <BusinessPageModel>[
          ...?shop.defaultBusinessPages,
          ...?shop.businessPages
        ].where((page) => page.slug == slug).firstOrNull;
    if (held() == null) {
      await Future.wait(<Future<void>>[
        shop.getBusinessPagesList('default'),
        shop.getBusinessPagesList('pages'),
      ]);
    }

    return held();
  }

  /// Applies the owner's rule for a link that names another market.
  ///
  /// Nothing happens for a link that names no market, for one that names the market the customer is
  /// on, for one that names a market the server does not list, while storefronts are off, or when the
  /// providers that would make the move are not in this tree — all of which is the app as it was.
  Future<void> _enterTheLinksMarket(ResolvedDeepLink resolved) async {
    final decision = DeepLinkStorefrontTarget.decide(
        named: resolved.storefront, context: context);
    final StorefrontCountry? target = decision.target;

    if (target == null || decision.step == DeepLinkStorefrontStep.openHere) {
      return;
    }

    if (decision.step == DeepLinkStorefrontStep.askFirst &&
        !await _askWhetherToFollow(target)) {
      return;
    }

    if (!mounted) return;

    final StorefrontSwitcher? switcher =
        DeepLinkStorefrontTarget.read<StorefrontSwitcher>(context);
    if (switcher != null) {
      await DeepLinkStorefrontTarget.move(switcher, target);
    }
  }

  /// Shows both markets and lets the customer decide. A sheet put away any other way is "stay",
  /// because moving a customer between markets is never the default answer to a question they did
  /// not answer.
  Future<bool> _askWhetherToFollow(StorefrontCountry target) async {
    final bool? follow = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => LinkToAnotherMarket(
          there: target,
          here: DeepLinkStorefrontTarget.read<StorefrontController>(context)
              ?.current),
    );

    return follow ?? false;
  }

  /// The brand screen opens on an id and a link carries a slug. The shop resolves one to the other;
  /// when it could not — an old link, an unpublished brand, no network — the brand list is a closer
  /// answer than the home screen.
  void _openBrand(ResolvedDeepLink resolved, RouteAction action) {
    if (resolved.subjectId == null) {
      RouterHelper.getBrandViewRoute(action: action);
      return;
    }

    RouterHelper.getBrandCategoryRoute(
      action: action,
      isBrand: true,
      id: resolved.subjectId,
      name: resolved.subjectName ?? '',
    );
  }

  void _openOrderTracking(ResolvedDeepLink resolved, RouteAction action) {
    final orderId = resolved.parameter;

    if (orderId == null || orderId.isEmpty) {
      RouterHelper.getGuestTrackOrderRoute(action: action);
      return;
    }

    // Whoever is not signed in tells the telephone of the order first.
    if (!context.read<AuthController>().isLoggedIn()) {
      RouterHelper.getGuestTrackOrderRoute(
          action: action, orderId: orderId, phone: resolved.phone);
      return;
    }

    RouterHelper.getTrackingResultRoute(orderID: orderId, action: action);
  }

  /// Not an app screen: the shop's own page opens in the browser and the app stays on home. An address the phone gives to this app is
  /// shown within it, or it would come straight back.
  Future<void> _openInBrowser(String webUrl) async {
    final uri = Uri.parse(AppConstants.baseUrl).resolve(webUrl);
    final bool comesBack = uri.host == Uri.parse(AppConstants.baseUrl).host &&
        ShopPaths.isClaimed(uri);

    try {
      await launchUrl(uri,
          mode: comesBack
              ? LaunchMode.inAppWebView
              : LaunchMode.externalApplication);
    } catch (_) {
      // A link that will not open leaves the customer on the home screen, not on a dead end.
    }
  }

  @override
  Widget build(BuildContext context) =>
      _AtTheGate(hasBack: GoRouter.of(context).canPop());
}

/// The gate of the garden opens while the shop says which page the link leads to. What is waited for is told only where it takes a moment,
/// and there is a way back wherever there is something behind it.
class _AtTheGate extends StatefulWidget {
  final bool hasBack;

  const _AtTheGate({required this.hasBack});

  @override
  State<_AtTheGate> createState() => _AtTheGateState();
}

class _AtTheGateState extends State<_AtTheGate> {
  static const double _high = 260;
  static const double _open = .62;
  static const Duration _moment = Duration(milliseconds: 1400);

  double _opening = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _opening = _open);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LavkooGround(
        child: SafeArea(
          child: Stack(children: [
            Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  GardenGate(opening: _opening, high: _high),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: LavkooMotion.of(context).isReduced
                        ? Duration.zero
                        : _moment,
                    curve: const Interval(.6, 1),
                    builder: (context, seen, child) =>
                        Opacity(opacity: seen, child: child),
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(getTranslated('link_is_opened', context)!,
                            textAlign: TextAlign.center,
                            style: tajawalBlack.copyWith(
                                fontSize: 21,
                                height: 1.4,
                                color: palette.text)),
                      ),
                      const SizedBox(height: 18),
                      const LavkooRings(width: 56),
                    ]),
                  ),
                ]),
              ),
            ),
            if (widget.hasBack)
              PositionedDirectional(
                top: 8,
                start: LavkooPage.gutter,
                child: LavkooRoundButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.of(context).pop()),
              ),
          ]),
        ),
      ),
    );
  }
}
