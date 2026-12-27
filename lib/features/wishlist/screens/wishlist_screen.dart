import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/widgets/wishlist_widget.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:provider/provider.dart';

class WishListScreen extends StatefulWidget {
  final bool fromDashboard;
  const WishListScreen({super.key, this.fromDashboard = false});
  @override
  State<WishListScreen> createState() => _WishListScreenState();
}

class _WishListScreenState extends State<WishListScreen> {
  final TextEditingController searchTextEditingController =
      TextEditingController();
  final DebounceHelper debounceHelper = DebounceHelper(milliseconds: 500);

  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _wasLoggedIn =
        Provider.of<AuthController>(context, listen: false).isLoggedIn();
    if (_wasLoggedIn) {
      Provider.of<WishListController>(context, listen: false).getWishList('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = context.watch<AuthController>().isLoggedIn();
    if (isLoggedIn && !_wasLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Provider.of<WishListController>(context, listen: false).getWishList('');
        }
      });
    }
    _wasLoggedIn = isLoggedIn;
    final wishes = context.watch<WishListController>();
    final list = wishes.wishList;

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) async {
        // As a dashboard tab the back gesture belongs to the dashboard.
        if (widget.fromDashboard) return;
        if (Provider.of<ProfileController>(context, listen: false)
                .userInfoModel ==
            null) {
          Provider.of<ProfileController>(context, listen: false)
              .getUserInfo(context);
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushReplacement, page: 'more');
        }
      },
      child: LavkooPage(
        screen: 'shop-wishlist',
        title: getTranslated('wishList', context)!,
        subtitle: isLoggedIn && (list?.isNotEmpty ?? false)
            ? countedWords(context, list!.length, 'items')
            : null,
        hasBack: !widget.fromDashboard,
        onRefresh: isLoggedIn
            ? () => wishes.getWishList(searchTextEditingController.text)
            : null,
        slivers: [
          if (!isLoggedIn)
            SliverFillRemaining(
              hasScrollBody: false,
              child: NotLoggedInWidget(
                  fromPage: widget.fromDashboard
                      ? '${RouterHelper.dashboardScreen}?page=wishlist'
                      : RouterHelper.wishListScreen,
                  onLoginSuccess: widget.fromDashboard
                      ? null
                      : () => RouterHelper.getWishListRoute(
                          action: RouteAction.pushReplacement)),
            )
          else ...[
            // Nothing to look among when nothing was kept and nothing was looked for.
            if ((list?.isNotEmpty ?? true) ||
                searchTextEditingController.text.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: LavkooSearchField(
                    controller: searchTextEditingController,
                    hint: getTranslated('search_products', context)!,
                    onChanged: (_) => debounceHelper.run(() =>
                        wishes.getWishList(searchTextEditingController.text)),
                    onClear: () => wishes.getWishList('', clearSearch: true),
                    onSearch: (written) {
                      if (written.trim().isNotEmpty) {
                        wishes.getWishList(written);
                      } else {
                        showCustomSnackBarWidget(
                            getTranslated('enter_somethings', context), context,
                            snackBarType: SnackBarType.warning);
                      }
                    },
                  ),
                ),
              ),
            if (list == null)
              const SliverToBoxAdapter(
                  child: LavkooSkeleton(count: 5, height: 132))
            else if (list.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: NoInternetOrDataScreenWidget(
                    isNoInternet: false,
                    message: searchTextEditingController.text.trim().isNotEmpty
                        ? 'no_product_found'
                        : 'no_wishlist_product',
                    icon: Images.noWishlist),
              )
            else
              SliverList.builder(
                itemCount: list.length,
                itemBuilder: (context, index) =>
                    WishListWidget(wishlistModel: list[index], index: index)
                        .animateListEntrance(index),
              ),
          ],
        ],
      ),
    );
  }
}
