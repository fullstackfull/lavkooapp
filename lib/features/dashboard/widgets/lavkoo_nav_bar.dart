import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The bottom bar of a signature theme: a slab of glass floating over the page, or docked to its
/// edge, with one pill that slides to the tab that was chosen. Search has the middle place and
/// opens a page of its own, so the pill never rests on it.
class LavkooNavBar extends StatelessWidget {
  const LavkooNavBar({
    super.key,
    required this.look,
    required this.currentIndex,
    required this.onTap,
    required this.screens,
  });

  final LavkooLook look;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavigationModel> screens;

  static const double height = 64;
  static const double _gap = 10;
  static const int _searchPlace = 2;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final floats = look.components.navFloats;
    final places = screens.length + 1;
    final selected =
        currentIndex < _searchPlace ? currentIndex : currentIndex + 1;
    final motion = LavkooMotion.of(context);

    final bar = SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth / places;
        final pill = (width - 8).clamp(48.0, 84.0);

        return Stack(children: [
          AnimatedPositionedDirectional(
            duration: motion.time(MotionFeature.mobileNav),
            curve: motion.curve,
            start: width * selected + (width - pill) / 2,
            top: 6,
            bottom: 6,
            width: pill,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: look.palette.primary,
                borderRadius: BorderRadius.circular(_corner - 6),
              ),
            ),
          ),
          Row(children: [
            for (int place = 0; place < places; place++)
              Expanded(
                child: place == _searchPlace
                    ? _Place(
                        look: look,
                        icon: Icons.search_rounded,
                        label: getTranslated('tab_search', context) ?? 'Search',
                        isSelected: false,
                        onTap: () => RouterHelper.getSearchRoute(
                            action: RouteAction.push),
                      )
                    : _tab(context, place < _searchPlace ? place : place - 1),
              ),
          ]),
        ]);
      }),
    );

    if (!floats) {
      return LavkooGlass(
        look: look,
        place: GlassPlace.mobileNav,
        corners: BorderRadius.vertical(top: Radius.circular(look.glass.radius)),
        child: Padding(padding: EdgeInsets.only(bottom: inset), child: bar),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, inset > _gap ? inset : _gap),
      child: LavkooGlass(
        look: look,
        place: GlassPlace.mobileNav,
        corners: BorderRadius.circular(_corner),
        child: bar,
      ),
    );
  }

  double get _corner =>
      look.components.navFloats ? look.glass.radius.clamp(12, height / 2) : 26;

  Widget _tab(BuildContext context, int index) {
    final screen = screens[index];
    final isSelected = index == currentIndex;
    final (IconData open, IconData chosen) = switch (screen.name) {
      'home' => (Icons.home_outlined, Icons.home_rounded),
      'categories' => (Icons.grid_view_outlined, Icons.grid_view_rounded),
      'wishList' => (Icons.favorite_border_rounded, Icons.favorite_rounded),
      _ => (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded),
    };
    final label = getTranslated(screen.name, context) ?? screen.name;

    if (!(screen.showCartIcon ?? false)) {
      return _Place(
        look: look,
        icon: isSelected ? chosen : open,
        label: label,
        isSelected: isSelected,
        onTap: () => onTap(index),
      );
    }

    final count =
        context.select<CartController, int>((cart) => cart.cartList.length);
    return _Place(
      look: look,
      icon: isSelected ? chosen : open,
      label: label,
      isSelected: isSelected,
      count: count,
      isBasket: true,
      onTap: () => onTap(index),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.look,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count = 0,
    this.isBasket = false,
  });

  final LavkooLook look;
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int count;

  /// Where a product thrown into the cart lands.
  final bool isBasket;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? look.palette.onPrimary : look.palette.text;
    final motion = LavkooMotion.of(context);
    final size = look.shape.iconSize + 2;

    Widget drawn = Icon(icon, size: size, color: color);
    if (isBasket) drawn = BasketMark(child: drawn);

    return Semantics(
      button: true,
      selected: isSelected,
      label: count == 0 ? label : '$label, $count',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: false,
        highlightShape: BoxShape.rectangle,
        child: SizedBox(
          height: LavkooNavBar.height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(clipBehavior: Clip.none, children: [
                AnimatedScale(
                  scale: isSelected && motion.moves(MotionFeature.mobileNav)
                      ? 1.08
                      : 1,
                  duration: motion.time(MotionFeature.mobileNav),
                  curve: motion.curve,
                  child: drawn,
                ),
                if (count > 0)
                  PositionedDirectional(
                    top: -5,
                    end: -8,
                    child: CountBadge(count: count, look: look),
                  ),
              ]),
              const SizedBox(height: 2),
              Padding(
                // Inside the pill, which is 4 narrower than its place on each side.
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.2),
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      height: 1.25,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many things are in the cart, riding its icon.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.look});

  final int count;
  final LavkooLook look;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return AnimatedSwitcher(
      duration: motion.time(MotionFeature.addToCart, .6),
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Container(
        key: ValueKey(count),
        constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: look.palette.accent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: look.palette.surface, width: 1.2),
        ),
        child: Text(
          count > 9 ? '9+' : '$count',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: look.palette.onAccent,
            fontSize: 9.5,
            height: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
