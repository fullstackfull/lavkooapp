import 'package:flutter/material.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/privacy/widgets/privacy_asks_once.dart';
import 'package:syriapharmacy/common/page/kept_copy_note.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/features/dashboard/screens/menu_screen.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/dropped_storefront_notice.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_maintenance_screen.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/screens/cart_screen.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';

import 'package:syriapharmacy/features/deal/controllers/flash_deal_controller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/connection.dart';
import 'package:syriapharmacy/helper/network_info.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/dashboard/widgets/app_exit_card_widget.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/features/category/screens/category_screen.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/wishlist/screens/wishlist_screen.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_page_transition.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:provider/provider.dart';

class DashBoardScreen extends StatefulWidget {
  final int? pageIndex;
  const DashBoardScreen({super.key, required this.pageIndex});
  @override
  DashBoardScreenState createState() => DashBoardScreenState();
}

class DashBoardScreenState extends State<DashBoardScreen> {
  int _pageIndex = 0;
  late List<NavigationModel> _screens;
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey = GlobalKey();
  final PageStorageBucket bucket = PageStorageBucket();
  final ZoomDrawerController _drawerController = ZoomDrawerController();

  bool singleVendor = false;

  @override
  void initState() {
    super.initState();

    Provider.of<FlashDealController>(context, listen: false)
        .getFlashDealList(true, true);
    Provider.of<SplashController>(context, listen: false)
        .getBusinessPagesList('default');
    Provider.of<SplashController>(context, listen: false)
        .getBusinessPagesList('pages');
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<CartController>(context, listen: false).mergeGuestCart();
      Provider.of<WishListController>(context, listen: false).getWishList('');
      Provider.of<ChatController>(context, listen: false)
          .getChatList(1, reload: false, userType: 0);
      Provider.of<ChatController>(context, listen: false)
          .getChatList(1, reload: false, userType: 1);
      Provider.of<RestockController>(context, listen: false)
          .getRestockProductList(1, getAll: true);
    }

    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    singleVendor = splashController.configModel?.businessMode == "single";
    Provider.of<SearchProductController>(context, listen: false)
        .getAuthorList(null);
    Provider.of<SearchProductController>(context, listen: false)
        .getPublishingHouseList(null);

    if (widget.pageIndex != null) {
      _pageIndex = widget.pageIndex!;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      HomePage.loadData(false);
    });
    // The approved tab set: الرئيسية / الأقسام / [بحث مركزي] / المفضلة / السلة.
    // Inbox, offers and more moved to the drawer menu, which pushes their routes.
    _screens = [
      NavigationModel(
        name: 'home',
        icon: Images.homeImage,
        screen: const HomePage(),
      ),
      NavigationModel(
          name: 'categories',
          icon: Images.category,
          screen: const CategoryScreen()),
      NavigationModel(
          name: 'wishList',
          icon: Images.wishImage,
          screen: const WishListScreen(fromDashboard: true)),
      NavigationModel(
          name: 'cart',
          icon: Images.cartArrowDownImage,
          screen: const CartScreen(showBackButton: false, fromDashboard: true),
          showCartIcon: true),
    ];

    NetworkInfo.checkConnectivity(context);
    HowFresh.isBack.addListener(_askAgain);
    Connection.isBack.addListener(_askAgain);
    _secrets.cameLate.addListener(_isKnownNow);
  }

  final SessionSecrets _secrets =
      SessionSecrets.of(di.sl<SharedPreferences>());

  /// The secure store of the phone was slow, and somebody is signed in after all.
  void _isKnownNow() {
    if (!mounted) return;
    context.read<AuthController>().isKnownNow();
    HowFresh.askAgain();
    _askAgain();
  }

  @override
  void dispose() {
    HowFresh.isBack.removeListener(_askAgain);
    Connection.isBack.removeListener(_askAgain);
    _secrets.cameLate.removeListener(_isKnownNow);
    super.dispose();
  }

  /// The app was away for a while: what the tabs show is asked for again, and stands until it is there.
  void _askAgain() {
    if (!mounted) return;
    HomePage.loadData(true, isBack: true);
    Provider.of<FlashDealController>(context, listen: false)
        .getFlashDealList(true, true);
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<WishListController>(context, listen: false).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    // A storefront the server has put in maintenance is not browsed: the customer is told, and can leave for another (J-08).
    if (StorefrontConfig.enabled &&
        context.watch<StorefrontController>().inMaintenance) {
      return const StorefrontMaintenanceScreen();
    }

    final isLtr =
        Provider.of<LocalizationController>(context, listen: false).isLtr;

    final look = LavkooLook.of(context);
    final width = MediaQuery.sizeOf(context).width;

    return PrivacyAsksOnce(
        child: ZoomDrawer(
        controller: _drawerController,
        menuScreenWidth: width,
        menuScreen: MenuScreen(
          covered: width * .39,
          selectedIndex: _pageIndex,
          onItemSelected: (index) {
            _setPage(index);
            _drawerController.toggle!();
          },
        ),
        mainScreen: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (_pageIndex != 0) {
              _setPage(0);
              return;
            } else {
              await Future.delayed(const Duration(milliseconds: 150));
              if (context.mounted) {
                if (_pageIndex == 0) {
                  showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    context: Get.context!,
                    builder: (_) => const AppExitCard(),
                  );
                }
              }
            }
            return;
          },
          child: Scaffold(
              key: _scaffoldKey,
              // The page runs on beneath a bar that floats, and is told how much of it the bar covers.
              extendBody: look.components.navFloats,
              // A customer whose chosen market the shop has closed was moved to another one during the splash, and nobody has told them
              // (I2-10.6). The notice draws its child unchanged and says so once, from here because here is where the customer is: the
              // screen that made the move is replaced a moment later.
              body: DroppedStorefrontNotice(
                child: IndexedStack(
                  index: _pageIndex,
                  children: [
                    for (final (place, tab) in _screens.indexed)
                      TickerMode(
                        // A tab that is not on screen does not move, holds no pane of glass and sends no photo to another page.
                        enabled: place == _pageIndex,
                        child: HeroMode(
                          enabled: place == _pageIndex,
                          child: LavkooComesUp(
                            isShown: place == _pageIndex,
                            child: PageStorage(bucket: bucket, child: tab.screen),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              bottomNavigationBar: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const KeptCopyNote(),
                  LavkooNavBar(
                    look: look,
                    currentIndex: _pageIndex,
                    onTap: _setPage,
                    screens: _screens,
                  ),
                ],
              ),
          ),
        ),
        borderRadius: 24.0,
        // ZoomDrawer makes its shadows by drawing the whole screen again, keys and all.
        showShadow: false,
        angle: isLtr ? -10.0 : 10.0,
        slideWidth: width * 0.75,
        menuBackgroundColor: PaneDecoration.stageOf(look.night).colors.last,
        mainScreenScale: 0.15,
        isRtl: !isLtr,
    ));
  }

  void _setPage(int pageIndex) {
    setState(() {
      _pageIndex = pageIndex;
    });
  }
}
