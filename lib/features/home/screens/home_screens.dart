import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/features/home/widgets/home_sections.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_counter.dart';
import 'package:syriapharmacy/common/page/lavkoo_product_list.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_refresh.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/features/product/enums/product_type.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/product/controllers/seller_product_controller.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/widgets/banners_widget.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/widgets/category_list_widget.dart';
import 'package:syriapharmacy/features/deal/controllers/featured_deal_controller.dart';
import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/floating_strips.dart';
import 'package:syriapharmacy/features/home/widgets/lavkoo_home_header.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/shop/controllers/shop_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_steps_aside.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:syriapharmacy/theme/experience/phone_strength.dart';



class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();

  /// [isBack] when the app was away for a while and nobody asked for anything.
  static Future<void> loadData(bool reload, {bool isBack = false}) async {
    // The themed home syncs on the same triggers as everything else here; costs one version
    // request when nothing changed, and nothing at all decides to render before it answers.
    final dynamicThemeController =
        Provider.of<DynamicThemeController>(Get.context!, listen: false);
    dynamicThemeController.sync(force: reload);

    // With a published theme the legacy home widgets are not in the tree, so the fetches that
    // exist only to feed them are pure network waste on every refresh. Read synchronously: at a
    // cold start this is still false (the sync above has not answered yet), so the legacy data
    // loads once as before and the fallback home is never empty; the saving applies to every
    // pull-to-refresh and resume after that. Anything another tab can read keeps loading always.
    final bool themedHome = dynamicThemeController.hasPublishedTheme;

    final flashDealController =
    Provider.of<FlashDealController>(Get.context!, listen: false);
    final shopController =
    Provider.of<ShopController>(Get.context!, listen: false);
    final categoryController =
    Provider.of<CategoryController>(Get.context!, listen: false);
    final bannerController =
    Provider.of<BannerController>(Get.context!, listen: false);
    final addressController =
    Provider.of<AddressController>(Get.context!, listen: false);
    final productController =
    Provider.of<ProductController>(Get.context!, listen: false);
    final brandController =
    Provider.of<BrandController>(Get.context!, listen: false);
    final featuredDealController =
    Provider.of<FeaturedDealController>(Get.context!, listen: false);
    final notificationController =
    Provider.of<NotificationController>(Get.context!, listen: false);
    final cartController =
    Provider.of<CartController>(Get.context!, listen: false);
    final profileController =
    Provider.of<ProfileController>(Get.context!, listen: false);
    final splashController =
    Provider.of<SplashController>(Get.context!, listen: false);

    if (flashDealController.flashDealList.isEmpty || reload) {
      // await flashDealController.getFlashDealList(reload, false);
    }

    splashController.initConfig(Get.context!, null, null);


    categoryController.getCategoryList(reload);

    bannerController.getBannerList();

    // The addresses are the customer's own and change by nobody else: an order that waits on another page is not disturbed for them.
    if (!isBack) addressController.getAddressList();

    // The basket stays in sight while it is read again.
    cartController.getCartData(Get.context!,
        reload: cartController.cartList.isEmpty);

    brandController.getBrandList(offset: 1, isUpdate: reload);

    featuredDealController.getFeaturedDealList();

    if (!themedHome) {
      if (categoryController.categoryList.isNotEmpty) {
        for (var category in categoryController.categoryList.take(5)) {
          categoryController.getCategoryPageHeaderData(category.id!);
        }
      }

      shopController.getAllSellerList(offset: 1, isUpdate: reload);
      shopController.getTopSellerList(offset: 1, isUpdate: reload);

      productController.getHomeCategoryProductList(reload);

      productController.getLatestProductList(1, isUpdate: reload);
      productController.getSelectedProductModel(1, isUpdate: reload);

      productController.getFeaturedProductModel(1, isUpdate: reload);

      productController.getRecommendedProduct();
      productController.findWhatYouNeed();
      productController.getJustForYouProduct(1, isUpdate: reload);
      productController.getMostDemandedProduct();
      productController.getMostSearchingProduct(1, isUpdate: reload);
      shopController.getMoreStore();

      productController.getClearanceAllProductList(1, isUpdate: reload);
    }

    if (notificationController.notificationModel?.notification?.isEmpty ??
        true) {
      notificationController.getNotificationList(1);
    } else if (reload) {
      notificationController.refresh();
    }

    if (Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn()) {
      if (!themedHome) {
        Provider.of<SellerProductController>(Get.context!, listen: false)
            .getShopAgainFromRecentStore();
        final orderController =
            Provider.of<OrderController>(Get.context!, listen: false);
        if ((orderController.deliveredOrderModel?.orders?.isEmpty ?? true) ||
            reload) {
          orderController.getOrderList(1, 'delivered', type: 'reorder');
        }
      }
      if (profileController.userInfoModel == null) {
        await profileController.getUserInfo(Get.context!);
      }
    }
  }
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _pageLength = ValueNotifier<double>(0);
  final ValueNotifier<double> _stripsHeight = ValueNotifier<double>(0);
  late final Listenable _pageMovesOrGrows =
      Listenable.merge([_scrollController, _pageLength]);

  bool singleVendor = false;
  @override
  void initState() {
    super.initState();

    singleVendor = Provider.of<SplashController>(context, listen: false)
        .configModel
        ?.businessMode ==
        "single";
  }

  @override
  Widget build(BuildContext context) {
    // One switch decides the whole page body: with a published theme the home CONTENT -
    // banner, categories, rails - comes exclusively from the Theme Builder, and the only
    // thing the old code still draws is the app's own header. Without one, the page is
    // exactly the app's original home. Never both: two banner sliders is a bug.
    final theme = context.watch<DynamicThemeController>();
    final bool useThemedHome = theme.hasPublishedTheme;

    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: true).configModel;
    final look = LavkooLook.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      // The page runs on under a floating bottom bar, and this stands above the bar.
      floatingActionButton: ValueListenableBuilder<double>(
        valueListenable: _stripsHeight,
        builder: (context, strips, button) => Padding(padding: EdgeInsets.only(
          bottom: strips + math.max(0, MediaQuery.paddingOf(context).bottom - MediaQuery.viewPaddingOf(context).bottom)),
          child: button),
        child: LavkooStepsAside(
          page: _pageMovesOrGrows,
          child: FloatingActionButton(
        tooltip: getTranslated('chat', context),
        onPressed: () {
          if (!Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
            showModalBottomSheet(
              context: context,
              builder: (context) => const NotLoggedInBottomSheetWidget(),
            );
          } else {
            final configModel = Provider.of<SplashController>(context, listen: false).configModel;
            final bool isVacationActive = ShopHelper.isVacationActive(
              context,
              startDate: configModel?.inhouseVacationAdd?.vacationStartDate,
              endDate: configModel?.inhouseVacationAdd?.vacationEndDate,
              vacationDurationType: configModel?.inhouseVacationAdd?.vacationDurationType,
              vacationStatus: configModel?.inhouseVacationAdd?.status == 1,
              isInHouseSeller: true,
            );

            Provider.of<ChatController>(context, listen: false).setUserTypeIndex(context, 1);
            RouterHelper.getChatScreenRoute(
              action: RouteAction.push,
              id: 0,
              name: configModel?.inHouseShop?.name ?? '',
              userType: 1,
              image: configModel?.inHouseShop?.imageFullUrl?.path ?? '',
              isShopOnVacation: isVacationActive,
              isShopTemporaryClosed: configModel?.inhouseTemporaryClose?.status ?? false,
            );
          }
        },
        backgroundColor: look.palette.surface,
        foregroundColor: look.palette.primary,
        elevation: 5,
        shape: CircleBorder(side: BorderSide(color: look.garden.strongLine)),
        child: const Icon(Icons.chat_bubble_outline_rounded, size: 24),
      ))),
      body: LavkooGround(
        child: Stack(
        children: [
          SafeArea(
            top: false,
              bottom: false,
              child: LavkooRefresh(
                from: LavkooHomeHeader.heightOf(context),
                onRefresh: () async {
                  HowFresh.askAgain();
                  await HomePage.loadData(true);
                },
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: (page) {
                    if (page.depth == 0) _pageLength.value = page.metrics.maxScrollExtent;
                    return false;
                  },
                  child: CustomScrollView(
                  controller: _scrollController,
                  scrollCacheExtent: useThemedHome
                      ? ScrollCacheExtent.viewport(PhoneStrength.instance.level.ahead)
                      : null,
                  slivers: [
                    LavkooHomeHeader(
                        look: look,
                        over: useThemedHome ? HomeLead.of(look, theme)?.look : null),
                    // The Theme Builder controls the home CONTENT only: when a theme is published, the composed sections are the page, and
                    // the header, search, drawer and navigation stay the app's own.
                    if (useThemedHome) ...const [
                      DynamicHomeSections.sliver(),
                      SliverToBoxAdapter(child: SizedBox(height: 120)),
                    ] else
                      ..._ownHome(context, configModel),
                  ],
                )),
              )).animateScreenEntrance(),
          if (useThemedHome)
            FloatingStrips(
                sections: theme.sections,
                height: _stripsHeight),
        ],
      )),
    );
  }

  /// The home of a market that has published no theme: everything the shop has, in the order a customer looks for it.
  List<Widget> _ownHome(BuildContext context, ConfigModel? configModel) {
    final products = context.watch<ProductController>();
    final banners = context.watch<BannerController>();
    final isKnown = context.read<AuthController>().isLoggedIn();
    final selected = products.selectedProductModel;
    final footer = banners.footerBannerList;

    final parts = <Widget>[
      const HomeAnnouncement(),
      LavkooCounter(
          products: (products.featuredProductModel ??
                  products.latestProductModel)
              ?.products,
          place: 'home',
          lead: (_) => const BannersWidget()),
      const CategoryListWidget(),
      const HomeFlashDeal(),
      const HomeFindWhatYouNeed(),
      if (isKnown) const HomeOrderAgain(),
      HomeBanner(banners.sideBarBanner, ratio: 1),
      HomeRail(
          title: 'featured_products',
          products: products.featuredProductModel == null
              ? null
              : products.featuredProductModel?.products ?? const [],
          onAll: () => RouterHelper.getViewAllProductScreenRoute(
              productType: ProductType.featuredProduct,
              action: RouteAction.push)),
      HomeBanner(banners.promoBannerMiddleTop, ratio: 3),
      const HomeDealOfTheDay(),
      HomeRail(
          title: 'clearance_sale',
          products: products.clearanceProductModel?.products ?? const [],
          onAll: () => RouterHelper.getClearanceSaleAllProductScreenRoute(
              action: RouteAction.push)),
      if (!singleVendor) const HomeTopShops(),
      HomeBanner(footer?.firstOrNull),
      HomeRail(
          title: 'latest_product',
          products: products.latestProductModel?.products ?? const [],
          onAll: () => RouterHelper.getViewAllProductScreenRoute(
              productType: ProductType.latestProduct,
              action: RouteAction.push)),
      HomeRail(
          title: 'just_for_you',
          products: products.justForYouProductModel?.products ?? const [],
          onAll: () => RouterHelper.getViewAllProductScreenRoute(
              productType: ProductType.justForYou, action: RouteAction.push)),
      HomeBanner(banners.promoBannerLeft, ratio: 1.1),
      HomeRail(
          title: 'featured_deals',
          products: context
                  .watch<FeaturedDealController>()
                  .featuredDealProductList ??
              const [],
          onAll: () => RouterHelper.getFeaturedDealScreenViewRoute()),
      HomeBanner(banners.promoBannerMiddleBottom, ratio: 3),
      const HomeMostSearched(),
      const HomeMostDemanded(),
      if (isKnown) const HomeShopAgain(),
      HomeBanner(banners.promoBannerRight, ratio: 1),
      HomeBanner(banners.promoBannerBottom, ratio: 5),
      if (!singleVendor) const HomeMoreShops(),
    ];

    return [
      for (final (index, part) in parts.indexed)
        SliverToBoxAdapter(
            child:
                index < 3 ? part : part.animateSectionEntrance(index: index)),
      const HomeCategoryRails(),
      const SliverToBoxAdapter(child: HomeFootBanners()),
      if (configModel?.brandSetting == "1")
        const SliverToBoxAdapter(child: HomeBrands()),
      SliverToBoxAdapter(
          child: HomeBanner(banners.mainSectionBanner, ratio: 2.6)),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 26),
          child: LavkooHeading(getTranslated('all_products', context) ?? ''),
        ),
      ),
      const LavkooPinned(child: HomeProductKinds()),
      LavkooProductList(
        products: selected == null ? null : selected.products ?? const [],
        controller: _scrollController,
        onPaginate: (offset) => products.getSelectedProductModel(offset),
        totalSize: selected?.totalSize,
        offset: selected?.offset,
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 120)),
    ];
  }
}
