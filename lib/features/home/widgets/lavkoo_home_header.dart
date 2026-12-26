import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/features/address/controllers/address_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The header of a signature home page.
///
/// At the top of the page it is open: the logo, where to deliver, and a search field, on the page's
/// own ground. As the page scrolls it gathers into one slab of glass that keeps the mark, the
/// search and the menu, and leaves the rest of the screen to the shop.
class LavkooHomeHeader extends StatelessWidget {
  const LavkooHomeHeader({super.key, required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
        pinned: true,
        delegate: _HeaderDelegate(
          look: look,
          inset: MediaQuery.paddingOf(context).top,
          // Words may be larger than the field was drawn for.
          field: MediaQuery.textScalerOf(context).scale(16) / 16 * 4 + 44,
          gathers: LavkooMotion.of(context).allows(MotionFeature.header),
        ),
      );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HeaderDelegate({
    required this.look,
    required this.inset,
    required this.field,
    required this.gathers,
  });

  final LavkooLook look;
  final double inset;
  final double field;

  /// Whether the header moves with the finger. Without it the two states only change places.
  final bool gathers;

  static const double _row = 48;
  static const double _pad = 8;

  @override
  double get minExtent => inset + field + _pad * 2 + (_isBar ? 0 : 4);

  @override
  double get maxExtent => inset + _row + field + _pad * 3 + 4;

  bool get _isBar => look.components.header == LookHeader.bar;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final travelled = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final t = gathers ? travelled : (travelled < .5 ? 0.0 : 1.0);
    final side = _isBar ? 0.0 : lerpDouble(4, 12, t)!;
    final isOpen = t < .6;

    return Stack(fit: StackFit.expand, children: [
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
        end: 8,
        top: inset + _pad - 20 * t,
        height: _row,
        child: IgnorePointer(
          ignoring: !isOpen,
          child: ExcludeSemantics(
            excluding: !isOpen,
            child: Opacity(
              opacity: (1 - t * 1.7).clamp(0, 1),
              child: _Identity(look: look),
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
        child: _SearchField(look: look, isInGlass: t > .5),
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
      old.inset != inset ||
      old.field != field ||
      old.gathers != gathers;
}

class _Identity extends StatelessWidget {
  const _Identity({required this.look});

  final LavkooLook look;

  @override
  Widget build(BuildContext context) {
    final logo = LavkooBrand(height: 25, onDark: look.isDark);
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
        _MenuButton(look: look),
        Expanded(child: Center(child: logo)),
        account,
      ]);
    }

    return Row(children: [
      logo,
      const SizedBox(width: 14),
      Expanded(child: _DeliverTo(look: look)),
      notifications,
      account,
      _MenuButton(look: look),
    ]);
  }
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
                          fontSize: 10.5,
                          height: 1.3,
                          color: look.palette.mutedText),
                    ),
                  ),
                  Flexible(
                    child: Row(children: [
                      Flexible(
                        child: Text(
                          city ??
                              getTranslated(
                                  'select_delivery_address', context) ??
                              '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: look.palette.text),
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 15, color: look.palette.mutedText),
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
        color: isInGlass
            ? palette.surface.withValues(alpha: look.isDark ? .35 : .55)
            : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: look.inputCorners,
          side: BorderSide(
              color: palette.border.withValues(alpha: isInGlass ? .6 : 1)),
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
                          TextStyle(fontSize: 13.5, color: palette.mutedText),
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
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 48,
        child: IconButton(
          onPressed: onTap,
          tooltip: label,
          iconSize: look.shape.iconSize + 2,
          color: look.palette.text,
          icon: Icon(icon),
        ),
      );
}
