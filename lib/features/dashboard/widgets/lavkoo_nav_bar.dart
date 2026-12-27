import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// The bottom bar of the shop: a slab of glass floating over the page, or docked to its edge, and
/// one lamp that stands out over it and travels to the tab that was chosen. Search has the middle
/// place and opens a page of its own, so the lamp never rests on it.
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

  /// Of the slab, and of the lamp over its upper edge.
  static const double _slab = 64;
  static const double _raised = 10;
  static const double height = _slab + _raised;

  static const double _gap = 10;
  static const int _searchPlace = 2;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final floats = look.components.navFloats;
    final foot = floats ? 0.0 : inset;

    return Padding(
      padding: floats
          ? EdgeInsets.fromLTRB(14, 0, 14, math.max(inset, _gap))
          : EdgeInsets.zero,
      child: SizedBox(
        height: height + foot,
        child: Stack(children: [
          Positioned.fill(
            top: _raised,
            child: LavkooGlass(
              look: look,
              place: GlassPlace.mobileNav,
              corners: floats
                  ? BorderRadius.circular(look.glass.radius.clamp(12, 34))
                  : BorderRadius.vertical(
                      top: Radius.circular(look.glass.radius)),
              child: const SizedBox.expand(),
            ),
          ),
          Positioned.fill(bottom: foot, child: _places(context)),
        ]),
      ),
    );
  }

  Widget _places(BuildContext context) {
    final places = screens.length + 1;
    final selected =
        currentIndex < _searchPlace ? currentIndex : currentIndex + 1;
    final motion = LavkooMotion.of(context);

    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth / places;
      final pool = (width - 8).clamp(48.0, 84.0);

      return Stack(clipBehavior: Clip.none, children: [
        AnimatedPositionedDirectional(
          duration: motion.time(MotionFeature.mobileNav, .9),
          curve: LavkooSpring.tight,
          start: width * selected + (width - pool) / 2,
          top: 0,
          bottom: 0,
          width: pool,
          child: _Lamp(look: look, place: selected),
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
                      onTap: () =>
                          RouterHelper.getSearchRoute(action: RouteAction.push),
                    )
                  : _tab(context, place < _searchPlace ? place : place - 1),
            ),
        ]),
      ]);
    });
  }

  Widget _tab(BuildContext context, int index) {
    final screen = screens[index];
    final isSelected = index == currentIndex;
    final (IconData open, IconData chosen) = switch (screen.name) {
      'home' => (Icons.home_outlined, Icons.home_rounded),
      'categories' => (Icons.grid_view_outlined, Icons.grid_view_rounded),
      'wishList' => (Icons.favorite_border_rounded, Icons.favorite_rounded),
      _ => (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded),
    };
    final isBasket = screen.showCartIcon ?? false;

    return _Place(
      look: look,
      icon: isSelected ? chosen : open,
      label: getTranslated(screen.name, context) ?? screen.name,
      isSelected: isSelected,
      count: isBasket
          ? context.select<CartController, int>((cart) => cart.cartList.length)
          : 0,
      isBasket: isBasket,
      onTap: () {
        if (!isSelected) LavkooTouch.selection();
        onTap(index);
      },
    );
  }
}

/// The lamp of the chosen tab and the pool of light under it, in which the tab's word stands. It is
/// drawn out a little while it travels.
class _Lamp extends StatefulWidget {
  const _Lamp({required this.look, required this.place});

  final LavkooLook look;
  final int place;

  static const double size = 46;

  /// Where its middle is, from the top of the bar.
  static const double middle = 24;

  @override
  State<_Lamp> createState() => _LampState();
}

class _LampState extends State<_Lamp> with SingleTickerProviderStateMixin {
  late final AnimationController _way = AnimationController(vsync: this);

  @override
  void didUpdateWidget(_Lamp old) {
    super.didUpdateWidget(old);
    final motion = LavkooMotion.of(context);
    if (old.place != widget.place && motion.moves(MotionFeature.mobileNav)) {
      _way
        ..duration = motion.time(MotionFeature.mobileNav, .76)
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = widget.look.garden.lampGlow;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, .1),
          radius: .62,
          colors: [
            light.withValues(alpha: light.a * .8),
            light.withValues(alpha: 0)
          ],
        ),
      ),
      child: CustomPaint(painter: _LampPainter(_way, widget.look)),
    );
  }
}

class _LampPainter extends CustomPainter {
  _LampPainter(this.way, this.look) : super(repaint: way);

  final Animation<double> way;
  final LavkooLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final drawnOut = way.isAnimating ? math.sin(way.value * math.pi) : 0.0;
    final lamp = Rect.fromCenter(
      center: Offset(size.width / 2, _Lamp.middle),
      width: _Lamp.size * (1 + .16 * drawnOut),
      height: _Lamp.size * (1 - .1 * drawnOut),
    );
    canvas
      ..drawOval(
          lamp.shift(const Offset(0, 7)).deflate(3),
          Paint()
            ..color = look.garden.lampGlow
                .withValues(alpha: (look.garden.lampGlow.a * 1.5).clamp(0, 1))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9))
      ..drawOval(lamp, Paint()..shader = look.garden.lamp.createShader(lamp))
      ..drawOval(
          lamp.deflate(.6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99FFF6E2), Color(0x14FFF6E2)],
            ).createShader(lamp));
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.look != look;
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

  /// Where a product thrown into the basket lands.
  final bool isBasket;

  /// How far under the lamp's middle the mark of a tab lies that is not chosen.
  static const double _lower = 9;
  static const double _wordRoom = 26;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final time = motion.time(MotionFeature.mobileNav, .7);
    final mark = _mark(time);

    return Semantics(
      button: true,
      selected: isSelected,
      label: count == 0 ? label : '$label, $count',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        highlightColor: Colors.transparent,
        child: SizedBox(
          height: LavkooNavBar.height,
          child: Stack(alignment: Alignment.topCenter, children: [
            AnimatedPositioned(
              duration:
                  motion.moves(MotionFeature.mobileNav) ? time : Duration.zero,
              curve: LavkooSpring.tight,
              top: _Lamp.middle - _Lamp.size / 2 + (isSelected ? 0 : _lower),
              width: _Lamp.size,
              height: _Lamp.size,
              child: Center(child: isBasket ? BasketMark(child: mark) : mark),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _wordRoom,
              child: _word(context, time),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _mark(Duration time) => Stack(clipBehavior: Clip.none, children: [
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(
              end: isSelected ? look.garden.lampInk : look.garden.secondInk),
          duration: time,
          builder: (context, color, _) =>
              Icon(icon, size: look.shape.iconSize + 3, color: color),
        ),
        if (count > 0)
          PositionedDirectional(
              top: -8, end: -11, child: LavkooCountMark(count)),
      ]);

  Widget _word(BuildContext context, Duration time) => Padding(
        // Inside the pool, which is 4 narrower than its place on each side.
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Align(
          alignment: Alignment.topCenter,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textScaler:
                  MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
              style: TextStyle(
                color:
                    isSelected ? look.palette.primary : look.garden.secondInk,
                fontSize: 12.5,
                height: 1.25,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
}
