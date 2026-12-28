import 'package:flutter/material.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/more/widgets/logout_confirm_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/theme_toggle.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Behind the shop: every way the bar under it does not carry, on the night the shop's page stands before.
class MenuScreen extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  /// How much of the width the shop's page, pushed aside, still stands before.
  final double covered;

  const MenuScreen({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.covered = 0,
  });

  /// No page of its own: a message to the customer stands on every page there is, and would stand here a second time.
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: LavkooStage(
          outline: const ScreenOutline(),
          light: const StageLight(at: .14, floor: .17, spread: .34),
          padding: EdgeInsetsDirectional.only(end: covered),
          child: SafeArea(
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Whose(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                      children: [
                        _tab(context, Icons.home_outlined, 'home', 0),
                        _tab(
                            context, Icons.grid_view_outlined, 'categories', 1),
                        _tab(context, Icons.shopping_bag_outlined,
                            'shopping_cart', 3),
                        _way(
                            context,
                            Icons.local_offer_outlined,
                            'offers_discounts',
                            () => RouterHelper.getOfferProductListScreenRoute(
                                action: RouteAction.push)),
                        _way(
                            context,
                            Icons.favorite_border_rounded,
                            'wishlist',
                            () => RouterHelper.getWishListRoute(
                                action: RouteAction.push)),
                        _way(
                            context,
                            Icons.receipt_long_outlined,
                            'my_orders',
                            () => RouterHelper.getOrderScreenRoute(
                                action: RouteAction.push)),
                        _way(
                            context,
                            Icons.chat_bubble_outline_rounded,
                            'messages_contact',
                            () => RouterHelper.getInboxScreenRoute(
                                action: RouteAction.push)),
                        _way(
                            context,
                            Icons.person_outline_rounded,
                            'my_account',
                            () => RouterHelper.getMoreRoute(
                                action: RouteAction.push)),
                        ThemeToggle(
                          builder: (isDark, toggle) => _MenuRow(
                              icon: isDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              title: isDark ? 'light_mode' : 'dark_mode',
                              onTap: toggle),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: LavkooLook.of(context).garden.line),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 10, 10, 14),
                    child: _InOrOut(),
                  ),
                  const _StripBelow(),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _tab(BuildContext context, IconData icon, String title, int place) =>
      _way(context, icon, title, () => onItemSelected(place),
          isHere: selectedIndex == place);

  Widget _way(
          BuildContext context, IconData icon, String title, VoidCallback go,
          {bool isHere = false}) =>
      _MenuRow(
        icon: icon,
        title: title,
        isHere: isHere,
        onTap: () {
          ZoomDrawer.of(context)?.close();
          go();
        },
      );
}

/// While the menu is open the strip under the phone's own bar belongs to it.
class _StripBelow extends StatelessWidget {
  const _StripBelow();

  @override
  Widget build(BuildContext context) {
    final strip = LavkooToTheEdge(
        color: PaneDecoration.stageOf(LavkooLook.of(context).night).colors.last,
        child: const SizedBox.shrink());
    final drawer = ZoomDrawer.of(context);
    if (drawer == null) return strip;

    return ValueListenableBuilder(
      valueListenable: drawer.stateNotifier,
      builder: (_, state, __) =>
          state == DrawerState.open || state == DrawerState.opening
              ? strip
              : const SizedBox.shrink(),
    );
  }
}

class _Whose extends StatelessWidget {
  const _Whose();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final user = context.watch<AuthController>().isLoggedIn()
        ? context.watch<ProfileController>().userInfoModel
        : null;
    if (user == null) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 26, 20, 16),
        child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: LavkooBrand(height: 40, onDark: true)),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 12, 10),
      child: Row(children: [
        LavkooWindow(
          outline: const NicheOutline(),
          child: SizedBox(
            width: 62,
            height: 78,
            child: ColoredBox(
              color: look.garden.strongFill,
              child: LavkooPictureOrLetter(
                  name: user.fullName,
                  picture: user.imageFullUrl?.path,
                  fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.fullName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tajawalBlack.copyWith(
                    fontSize: 20, height: 1.25, color: look.palette.text)),
            Text(user.email ?? '',
                textDirection: TextDirection.ltr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.4, color: look.garden.secondInk)),
          ]),
        ),
      ]),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(
      {required this.icon,
      required this.title,
      required this.onTap,
      this.isHere = false});

  final IconData icon;

  /// A key of the language files.
  final String title;
  final VoidCallback onTap;

  /// Whether this is the page the shop stands open at.
  final bool isHere;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      selected: isHere,
      child: InkWell(
        onTap: onTap,
        borderRadius: look.innerCorners,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(children: [
            if (isHere)
              LavkooRoundPlate(
                  isLit: true,
                  child: Icon(icon, size: 21, color: look.garden.lampInk))
            else
              SizedBox.square(
                  dimension: 44,
                  child: Icon(icon, size: 23, color: look.garden.sandText)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(getTranslated(title, context)!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (isHere ? textBold : textMedium)
                      .copyWith(fontSize: 17, color: look.palette.text)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _InOrOut extends StatelessWidget {
  const _InOrOut();

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthController>().logOut();
    if (!context.mounted) return;
    forgetTheCustomer(context);
    RouterHelper.getSplashRoute(action: RouteAction.pushNamedAndRemoveUntil);
  }

  @override
  Widget build(BuildContext context) => context
          .watch<AuthController>()
          .isLoggedIn()
      ? _MenuRow(
          icon: Icons.logout_rounded,
          title: 'logout',
          onTap: () => _signOut(context))
      : _MenuRow(
          icon: Icons.login_rounded,
          title: 'login',
          onTap: () => RouterHelper.getLoginRoute(action: RouteAction.push));
}
