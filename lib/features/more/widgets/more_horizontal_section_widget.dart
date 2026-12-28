import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer has here, as things and not as words: the parcels, what is in the bag and what is wished for, and under them
/// the four ways taken most.
class MoreHorizontalSection extends StatelessWidget {
  const MoreHorizontalSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.watch<AuthController>().isLoggedIn();
    final wishes = context.watch<WishListController>().wishList ?? const [];
    final cart = context.watch<CartController>().cartList;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
      child: Column(children: [
        if (isSignedIn)
          _Parcels(
              context.watch<ProfileController>().userInfoModel?.totalOrder ??
                  0),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _Things(
                title: 'cart',
                count: cart.length,
                photos: [
                  for (final line in cart)
                    line.productInfo?.thumbnailFullUrl?.path ??
                        line.thumbnailFullUrl?.path ??
                        ''
                ],
                whenEmpty: LavkooScene.bagEmpty,
                onTap: () =>
                    RouterHelper.getCartScreenRoute(action: RouteAction.push),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Things(
                title: 'wishlist',
                count: wishes.length,
                photos: [
                  for (final wish in wishes)
                    wish.productFullInfo?.thumbnailFullUrl?.path ?? ''
                ],
                whenEmpty: LavkooScene.heart,
                onTap: () =>
                    RouterHelper.getWishListRoute(action: RouteAction.push),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        const _OftenTaken(),
      ]),
    );
  }
}

/// Everything ordered so far, behind the widest door of the page.
class _Parcels extends StatelessWidget {
  const _Parcels(this.orders);

  final double orders;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 10, 8),
      onTap: () => RouterHelper.getOrderScreenRoute(isBackButtonExist: true),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(getTranslated('orders', context)!,
                style: tajawalHeavy.copyWith(
                    fontSize: 19, height: 1.4, color: look.palette.text)),
            Text(orders.toStringAsFixed(0),
                style: look.figure(34, color: look.garden.sandText)),
          ]),
        ),
        const LavkooStill(LavkooScene.parcel, size: 108, hasHalo: false),
      ]),
    );
  }
}

/// A door with a look at what stands behind it.
class _Things extends StatelessWidget {
  const _Things(
      {required this.title,
      required this.count,
      required this.photos,
      required this.whenEmpty,
      required this.onTap});

  /// A key of the language files.
  final String title;
  final int count;
  final List<String> photos;
  final LavkooScene whenEmpty;
  final VoidCallback onTap;

  static const Size _photo = Size(54, 68);
  static const double _step = 38;
  static const int _shown = 3;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final seen = photos.take(_shown).toList();

    return LavkooPane(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: _photo.height,
          child: seen.isEmpty
              ? LavkooStill(whenEmpty, size: _photo.height, hasHalo: false)
              : Stack(clipBehavior: Clip.none, children: [
                  SizedBox(width: _photo.width + _step * (seen.length - 1)),
                  for (final (at, photo) in seen.indexed.toList().reversed)
                    PositionedDirectional(
                      start: _step * at,
                      child: LavkooWindow(
                        outline: const NicheOutline(),
                        child: CustomImageWidget(
                            image: photo,
                            width: _photo.width,
                            height: _photo.height,
                            fit: BoxFit.cover),
                      ),
                    ),
                ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text(getTranslated(title, context)!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    textBold.copyWith(fontSize: 16, color: look.palette.text)),
          ),
          if (count > 0)
            Text('$count', style: look.figure(20, color: look.garden.sandText)),
        ]),
      ]),
    );
  }
}

/// The ways that are taken most, small lamps in a row.
class _OftenTaken extends StatelessWidget {
  const _OftenTaken();

  @override
  Widget build(BuildContext context) {
    final news = context.watch<AuthController>().isLoggedIn()
        ? context
                .watch<NotificationController>()
                .notificationModel
                ?.newNotificationItem ??
            0
        : 0;

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Way(
          icon: Icons.location_on_outlined,
          title: 'addresses',
          onTap: () =>
              RouterHelper.getAddressListScreen(action: RouteAction.push)),
      _Way(
          icon: Icons.notifications_none_rounded,
          title: 'notification',
          count: news,
          onTap: () =>
              RouterHelper.getNotificationRoute(action: RouteAction.push)),
      _Way(
          icon: Icons.route_outlined,
          title: 'TRACK_ORDER',
          onTap: () =>
              RouterHelper.getGuestTrackOrderRoute(action: RouteAction.push)),
      _Way(
          icon: Icons.settings_outlined,
          title: 'settings',
          onTap: () => RouterHelper.getSettingsRoute(action: RouteAction.push)),
    ]);
  }
}

class _Way extends StatelessWidget {
  const _Way(
      {required this.icon,
      required this.title,
      required this.onTap,
      this.count = 0});

  final IconData icon;

  /// A key of the language files.
  final String title;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: look.innerCorners,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              Stack(clipBehavior: Clip.none, children: [
                LavkooRoundPlate(
                    size: 58,
                    child: Icon(icon, size: 25, color: look.garden.sandText)),
                if (count > 0)
                  PositionedDirectional(
                      top: -3, end: -5, child: LavkooCountMark(count)),
              ]),
              const SizedBox(height: 9),
              Text(getTranslated(title, context)!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: textMedium.copyWith(
                      fontSize: 14, height: 1.3, color: look.palette.text)),
            ]),
          ),
        ),
      ),
    );
  }
}
