import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/domain/models/wishlist_model.dart';
import 'package:syriapharmacy/features/wishlist/widgets/empty_shelf.dart';
import 'package:syriapharmacy/features/wishlist/widgets/wishlist_widget.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a customer keeps, standing on their own shelves: two products to a board across the whole
/// page, each in its niche with its heart.
class WishListScreen extends StatefulWidget {
  final bool fromDashboard;
  const WishListScreen({super.key, this.fromDashboard = false});
  @override
  State<WishListScreen> createState() => _WishListScreenState();
}

class _WishListScreenState extends State<WishListScreen> {
  final TextEditingController _words = TextEditingController();
  final FocusNode _field = FocusNode();
  final DebounceHelper _pause = DebounceHelper(milliseconds: 500);

  bool _wasLoggedIn = false;
  bool _isLooking = false;

  /// Where each product stood when the shelves were last drawn. One that stands elsewhere now goes
  /// there from its old place.
  Map<int?, int> _places = const {};

  @override
  void initState() {
    super.initState();
    _wasLoggedIn = context.read<AuthController>().isLoggedIn();
    if (_wasLoggedIn) context.read<WishListController>().getWishList('');
  }

  @override
  void dispose() {
    _pause.dispose();
    _words.dispose();
    _field.dispose();
    super.dispose();
  }

  void _askOnceSignedIn(bool isLoggedIn) {
    if (isLoggedIn && !_wasLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<WishListController>().getWishList('');
      });
    }
    _wasLoggedIn = isLoggedIn;
  }

  /// As a tab of the dashboard the way back belongs to the dashboard.
  void _onLeft() {
    if (widget.fromDashboard) return;
    final profile = context.read<ProfileController>();
    if (profile.userInfoModel != null) return;
    profile.getUserInfo(context);
    RouterHelper.getDashboardRoute(
        action: RouteAction.pushReplacement, page: 'more');
  }

  void _look() {
    setState(() => _isLooking = !_isLooking);
    if (_isLooking) {
      _field.requestFocus();
      return;
    }
    if (_words.text.isEmpty) return;
    _words.clear();
    context.read<WishListController>().getWishList('');
  }

  void _lookFor(String written) {
    if (written.trim().isNotEmpty) {
      context.read<WishListController>().getWishList(written);
      return;
    }
    showCustomSnackBarWidget(
        getTranslated('enter_somethings', context), context,
        snackBarType: SnackBarType.warning);
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthController>().isLoggedIn();
    _askOnceSignedIn(isLoggedIn);
    final wishes = context.watch<WishListController>();
    final kept = wishes.wishList;
    final takenAway = wishes.takenAway;
    final isKeeping = isLoggedIn && (kept?.isNotEmpty ?? false);

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) => _onLeft(),
      child: LavkooPage(
        screen: 'shop-wishlist',
        title: getTranslated('wishList', context)!,
        subtitle:
            isKeeping ? countedWords(context, kept!.length, 'items') : null,
        hasBack: !widget.fromDashboard,
        onRefresh: isLoggedIn ? () => wishes.getWishList(_words.text) : null,
        actions: [
          if (isKeeping || _isLooking)
            LavkooRoundButton(
              icon: _isLooking ? Icons.close_rounded : Icons.search_rounded,
              label: getTranslated(
                  _isLooking ? 'close' : 'search_in_favourites', context)!,
              onTap: _look,
            ),
        ],
        slivers: !isLoggedIn
            ? [SliverToBoxAdapter(child: _forAGuest())]
            : [
                if (_isLooking) SliverToBoxAdapter(child: _searchField(wishes)),
                if (kept == null)
                  const SliverToBoxAdapter(
                      child: LavkooIfReached(child: ShelvesOnTheirWay()))
                else if (kept.isEmpty && takenAway == null)
                  SliverToBoxAdapter(child: _nothing())
                else
                  _shelves(_withThePlaceOf(takenAway, kept), wishes),
              ],
      ),
    );
  }

  Widget _searchField(WishListController wishes) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: LavkooSearchField(
          controller: _words,
          focusNode: _field,
          hint: getTranslated('search_in_favourites', context)!,
          onChanged: (_) => _pause.run(() {
            if (mounted && _isLooking) wishes.getWishList(_words.text);
          }),
          onClear: () => wishes.getWishList(''),
          onSearch: _lookFor,
        ),
      );

  /// What is kept, and what was just taken away where it stood: the others keep their places.
  List<WishlistModel> _withThePlaceOf(
      WishlistModel? takenAway, List<WishlistModel> kept) {
    if (takenAway == null) return kept;
    final place = _places[takenAway.productId] ?? kept.length;
    return [...kept]..insert(math.min(place, kept.length), takenAway);
  }

  Widget _shelves(List<WishlistModel> standing, WishListController wishes) {
    final before = _places;
    WidgetsBinding.instance.addPostFrameCallback((_) => _places = {
          for (final (place, wish) in standing.indexed) wish.productId: place,
        });
    const wide = WishListShelf.places;

    return SliverList.builder(
      itemCount: (standing.length / wide).ceil(),
      itemBuilder: (context, shelf) => Padding(
        padding: const EdgeInsets.only(bottom: 26),
        child: WishListShelf(
          wishes: standing.skip(shelf * wide).take(wide).toList(),
          first: shelf * wide,
          before: before,
          takenAway: wishes.takenAway?.productId,
          isPuttingBack: wishes.isAsked(wishes.takenAway?.productId),
          onPutBack: wishes.addWishList,
        ),
      ),
    );
  }

  Widget _nothing() {
    final isLookedFor = _words.text.trim().isNotEmpty;

    return EmptyShelf(
      scene: isLookedFor ? LavkooScene.searchNone : LavkooScene.heart,
      title: getTranslated(
          isLookedFor
              ? 'nothing_in_favourites_matches'
              : 'no_wishlist_product', context)!,
      action: isLookedFor
          ? null
          : CustomButton(
              buttonText: getTranslated('continue_shopping', context),
              onTap: _toTheShop),
    );
  }

  Widget _forAGuest() => EmptyShelf(
        scene: LavkooScene.heart,
        title: getTranslated('please_login', context)!,
        note: getTranslated('sign_in_to_keep_favourites', context),
        action: Column(children: [
          CustomButton(
            buttonText: getTranslated('login', context),
            onTap: () => RouterHelper.getLoginRoute(
              fromPage: widget.fromDashboard
                  ? '${RouterHelper.dashboardScreen}?page=wishlist'
                  : RouterHelper.wishListScreen,
              onLoginSuccess: widget.fromDashboard
                  ? null
                  : () => RouterHelper.getWishListRoute(
                      action: RouteAction.pushReplacement),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _toTheShop,
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(getTranslated('back_to_home', context)!,
                style: textBold.copyWith(
                    fontSize: 14,
                    color: LavkooLook.of(context).palette.primary)),
          ),
        ]),
      );

  void _toTheShop() =>
      RouterHelper.getDashboardRoute(action: RouteAction.push, page: 'home');
}
