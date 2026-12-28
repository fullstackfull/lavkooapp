import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/features/splash/widgets/logo_place.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The header of a signature home page.
///
/// At the top of the page it is open: the logo, where to deliver, and a search field, on the page's
/// own ground or over the picture that leads the page. As the page scrolls it gathers into one slab
/// of glass that keeps the mark, the search and the menu, and leaves the rest of the screen to the
/// shop.
class LavkooHomeHeader extends StatelessWidget {
  const LavkooHomeHeader({super.key, required this.look, this.over});

  final LavkooLook look;

  /// The look of the picture that lies under it while it is open, where one does.
  final LavkooLook? over;

  /// How high it is while it is open.
  static double heightOf(BuildContext context) => _HeaderDelegate.heightOf(
      MediaQuery.paddingOf(context).top, _field(context));

  // Words may be larger than the field was drawn for.
  static double _field(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) / 16 * 4 + 44;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
        pinned: true,
        delegate: _HeaderDelegate(
          look: look,
          over: over ?? look,
          inset: MediaQuery.paddingOf(context).top,
          field: _field(context),
          gathers: LavkooMotion.of(context).allows(MotionFeature.header),
        ),
      );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HeaderDelegate({
    required this.look,
    required this.over,
    required this.inset,
    required this.field,
    required this.gathers,
  });

  final LavkooLook look;

  /// The look of what lies under the header while it is open.
  final LavkooLook over;
  final double inset;
  final double field;

  /// Whether the header moves with the finger. Without it the two states only change places.
  final bool gathers;

  static const double _row = 48;
  static const double _pad = 8;

  @override
  double get minExtent => inset + field + _pad * 2 + (_isBar ? 0 : 4);

  @override
  double get maxExtent => heightOf(inset, field);

  static double heightOf(double inset, double field) =>
      inset + _row + field + _pad * 3 + 4;

  bool get _isBar => look.components.header == LookHeader.bar;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final travelled = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final t = gathers ? travelled : (travelled < .5 ? 0.0 : 1.0);
    final side = _isBar ? 0.0 : lerpDouble(4, 12, t)!;
    final isOpen = t < .6;
    final worn = t < .5 ? over : look;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            worn.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: worn.brightness,
      ),
      child: _slab(t, side: side, isOpen: isOpen, worn: worn),
    );
  }

  Widget _slab(double t,
      {required double side, required bool isOpen, required LavkooLook worn}) {
    // The slab's shadow falls on the page below the header.
    return Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
      // The page's own ground behind the clock, where what is scrolled would run through beside the slab.
      if (!_isBar)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: inset + field * .6,
          child: LavkooGroundPatch(strength: t, softEdge: field * .6),
        ),
      Positioned(
        left: side,
        right: side,
        top: _isBar ? 0 : inset + 2 - (1 - t) * 2,
        bottom: _isBar ? 0 : 2,
        child: LavkooGlass(
          look: look,
          place: GlassPlace.header,
          strength: t,
          corners: _isBar
              ? BorderRadius.zero
              : BorderRadius.circular(look.glass.radius),
          child: const SizedBox.expand(),
        ),
      ),
      PositionedDirectional(
        start: 16,
        end: 16,
        top: inset + _pad - 20 * t,
        height: _row,
        child: IgnorePointer(
          ignoring: !isOpen,
          child: ExcludeSemantics(
            excluding: !isOpen,
            child: Opacity(
              opacity: (1 - t * 1.7).clamp(0, 1),
              child: _Identity(look: over),
            ),
          ),
        ),
      ),
      PositionedDirectional(
        start: side + lerpDouble(12, 8, t)!,
        width: 56,
        bottom: _pad + 2,
        height: field,
        child: IgnorePointer(
          child: Opacity(
            opacity: ((t - .5) * 2).clamp(0, 1),
            child: Center(
              child: LavkooBrand(
                  height: 17, onDark: look.isDark, isMonogram: true),
            ),
          ),
        ),
      ),
      PositionedDirectional(
        start: lerpDouble(16, side + 68, t),
        end: lerpDouble(16, side + 54, t),
        bottom: _pad + 2,
        height: field,
        child: _SearchField(look: worn, isInGlass: t > .5),
      ),
      PositionedDirectional(
        end: side + 3,
        width: 48,
        bottom: _pad + 2,
        height: field,
        child: IgnorePointer(
          ignoring: isOpen,
          child: ExcludeSemantics(
            excluding: isOpen,
            child: Opacity(
              opacity: ((t - .5) * 2).clamp(0, 1),
              child: _MenuButton(look: look),
            ),
          ),
        ),
      ),
    ]);
  }

  @override
  bool shouldRebuild(_HeaderDelegate old) =>
      old.look != look ||
      old.over != over ||
      old.inset != inset ||
      old.field != field ||
      old.gathers != gathers;
}

class _Identity extends StatelessWidget {
  const _Identity({required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) {
    final logo = LogoPlace(
      onDark: look.isDark,
      child: LavkooBrand(height: 27, onDark: look.isDark),
    );
    final account = _HeaderAction(
      look: look,
      icon: Icons.person_outline_rounded,
      label: getTranslated('my_account', context) ?? '',
      onTap: () => RouterHelper.getMoreRoute(action: RouteAction.push),
    );
    final notifications = _HeaderAction(
      look: look,
      icon: Icons.notifications_none_rounded,
      label: getTranslated('notification', context) ?? '',
      onTap: () => RouterHelper.getNotificationRoute(action: RouteAction.push),
    );

    if (look.components.header == LookHeader.centered) {
      return Row(children: [
        _Plate(look: look, children: [_MenuButton(look: look)]),
        Expanded(child: Center(child: logo)),
        _Plate(look: look, children: [account]),
      ]);
    }

    return Row(children: [
      logo,
      const SizedBox(width: 14),
      Expanded(child: _DeliverTo(look: look)),
      const SizedBox(width: 8),
      _Plate(look: look, children: [
        notifications,
        account,
        _MenuButton(look: look),
      ]),
    ]);
  }
}

/// The one plate of glass the buttons of the header stand on.
class _Plate extends StatelessWidget {
  const _Plate({required this.look, required this.children});

  final LavkooLook look;
  final List<Widget> children;

  static const double height = 46;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Material(
          color: look.isDark
              ? look.garden.fill
              : look.garden.paneOver.withValues(alpha: .7),
          shape: StadiumBorder(side: BorderSide(color: look.garden.line)),
          clipBehavior: Clip.antiAlias,
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );
}

class _DeliverTo extends StatelessWidget {
  const _DeliverTo({required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) => Consumer<AddressController>(
        builder: (context, address, _) {
          final list = address.addressList ?? const [];
          final chosen = address.selectAddressIndex;
          final city = list.isEmpty
              ? null
              : list[chosen >= 0 && chosen < list.length ? chosen : 0].city;

          return InkWell(
            borderRadius: look.inputCorners,
            onTap: () =>
                RouterHelper.getAddressListScreen(action: RouteAction.push),
            child: SizedBox(
              height: 48,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      getTranslated('delivery_to', context) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          color: look.garden.secondInk),
                    ),
                  ),
                  Flexible(
                    child: Row(children: [
                      Flexible(
                        child: Text(
                          city ??
                              getTranslated('your_delivery_address', context) ??
                              '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: look.palette.text),
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 17, color: look.garden.sandText),
                    ]),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.look, required this.isInGlass});

  final LavkooLook look;
  final bool isInGlass;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final hasExamples = SearchExamples.of(context).isNotEmpty;

    return Semantics(
      button: true,
      child: Material(
        color: look.isDark
            ? look.garden.fill
            : look.garden.paneOver.withValues(alpha: isInGlass ? .5 : .86),
        shape: RoundedRectangleBorder(
          borderRadius: look.inputCorners,
          side: BorderSide(
              color: isInGlass ? look.garden.line : look.garden.strongLine),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => RouterHelper.getSearchRoute(action: RouteAction.push),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 12),
            child: Row(children: [
              Icon(Icons.search_rounded,
                  size: look.shape.iconSize, color: palette.primary),
              const SizedBox(width: 10),
              Expanded(
                child: SearchExamples(
                  usual: getTranslated('search_products_hint', context) ?? '',
                  builder: (context, words) => AnimatedSwitcher(
                    duration: LavkooMotion.of(context).duration,
                    layoutBuilder: (current, before) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...before, if (current != null) current]),
                    child: Text(
                      words,
                      key: ValueKey(words),
                      // An example is not what the field is called.
                      semanticsLabel: hasExamples
                          ? getTranslated('search_product', context)
                          : null,
                      textDirection: directionOf(words),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 14, color: look.garden.secondInk),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) => _HeaderAction(
        look: look,
        icon: Icons.menu_rounded,
        label: MaterialLocalizations.of(context).openAppDrawerTooltip,
        onTap: () => ZoomDrawer.of(context)?.toggle(),
      );
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.look,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final LavkooLook look;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 44,
        height: 48,
        child: IconButton(
          onPressed: onTap,
          tooltip: label,
          padding: EdgeInsets.zero,
          iconSize: look.shape.iconSize + 1,
          color: look.palette.text,
          icon: Icon(icon),
        ),
      );
}
