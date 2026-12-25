import 'package:flutter/material.dart';
import 'package:add_to_cart_animation/add_to_cart_animation.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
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
import 'package:syriapharmacy/features/health/health_home_screen.dart';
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
  final GlobalKey<CartIconKey> _cartNavKey = GlobalKey<CartIconKey>();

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
  }

  @override
  Widget build(BuildContext context) {
    // A storefront the server has put in maintenance is not browsed: the customer is told, and can leave for another (J-08).
    if (StorefrontConfig.enabled &&
        context.watch<StorefrontController>().inMaintenance) {
      return const StorefrontMaintenanceScreen();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLtr =
        Provider.of<LocalizationController>(context, listen: false).isLtr;

    final look = LavkooLook.of(context);

    return ZoomDrawer(
        controller: _drawerController,
        menuScreen: MenuScreen(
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
          child: AddToCartAnimation(
            cartKey: _cartNavKey,
            height: 30,
            width: 30,
            opacity: 0.85,
            dragAnimation: const DragToCartAnimationOptions(
              rotation: true,
            ),
            jumpAnimation: const JumpAnimationOptions(),
            createAddToCartAnimation: (addToCartAnimationMethod) {
              AppConstants.runAddToCartAnimation = addToCartAnimationMethod;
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
                        // A tab that is not on screen does not move, and holds no pane of glass.
                        enabled: place == _pageIndex,
                        child: PageStorage(bucket: bucket, child: tab.screen),
                      ),
                  ],
                ),
              ),
              bottomNavigationBar: LavkooNavBar(
                      look: look,
                      currentIndex: _pageIndex,
                      onTap: _setPage,
                      screens: _screens,
                    ),
            ),
          ),
        ),
        borderRadius: 24.0,
        // Disable showShadow because ZoomDrawer implements shadows by duplicating the entire
        // mainScreen widget tree under different Transform parents, which violates the uniqueness 
        // constraint of the GlobalKey (_cartNavKey) used by AddToCartIcon inside the mainScreen.
        showShadow: false,
        angle: isLtr ? -10.0 : 10.0,
        drawerShadowsBackgroundColor: (isDark
                ? Theme.of(context).scaffoldBackgroundColor
                : Theme.of(context).primaryColor)
            .withOpacity(0.3),
        slideWidth: MediaQuery.of(context).size.width * 0.75,
        menuBackgroundColor: isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : Theme.of(context).primaryColor,
        mainScreenScale: 0.15,
        isRtl: !isLtr,
    );
  }

  void _setPage(int pageIndex) {
    setState(() {
      _pageIndex = pageIndex;
    });
  }
}
