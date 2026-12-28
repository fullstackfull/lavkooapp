import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_goal.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dashboard/models/navigation_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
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

    final bar = Padding(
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

    // What runs on beneath a floating bar goes out in the ground, and is not read through the glass.
    return !floats
        ? bar
        : Stack(children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: LavkooGroundPatch(isAtTheFoot: true, softEdge: height),
              ),
            ),
            bar,
          ]);
  }

  Widget _places(BuildContext context) {
    final words = [
      for (final screen in screens)
        getTranslated(screen.name, context) ?? screen.name,
    ]..insert(_searchPlace, getTranslated('tab_search', context) ?? 'Search');
    final selected =
        currentIndex < _searchPlace ? currentIndex : currentIndex + 1;
    final motion = LavkooMotion.of(context);

    return LayoutBuilder(builder: (context, box) {
      final room = _Room.of(context, words, box.maxWidth, look);
      final pool = (box.maxWidth / words.length - 8).clamp(48.0, 84.0);

      return Stack(clipBehavior: Clip.none, children: [
        LavkooFollow(
          to: room.middleOf(selected),
          time: motion.moves(MotionFeature.mobileNav)
              ? motion.time(MotionFeature.mobileNav)
              : Duration.zero,
          builder: (context, middle, speed) => PositionedDirectional(
            start: middle - pool / 2,
            top: 0,
            bottom: 0,
            width: pool,
            child: _Lamp(look: look, speed: speed),
          ),
        ),
        Row(children: [
          for (final (place, word) in words.indexed)
            SizedBox(
              width: room.widths[place],
              child: place == _searchPlace
                  ? _Place(
                      look: look,
                      icon: Icons.search_rounded,
                      label: word,
                      wordSize: room.wordSize,
                      isSelected: false,
                      onTap: () =>
                          RouterHelper.getSearchRoute(action: RouteAction.push),
                    )
                  : _tab(context, place < _searchPlace ? place : place - 1,
                      word, room.wordSize),
            ),
        ]),
      ]);
    });
  }

  Widget _tab(BuildContext context, int index, String word, double wordSize) {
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
      label: word,
      wordSize: wordSize,
      isSelected: isSelected,
      count: isBasket
          ? context.select<CartController, int>((cart) => cart.cartList.length)
          : 0,
      isBasket: isBasket,
      way: isBasket
          ? context
              .select<CartController, double?>((cart) => cart.wayToFreeDelivery)
          : null,
      onTap: () {
        if (!isSelected) LavkooTouch.selection();
        onTap(index);
      },
    );
  }
}

/// How the bar is shared out: each place is as wide as its word asks for, and what is over goes to
/// all alike. Where there is not enough for every word, all of them are written smaller, so that
/// none looks less than its neighbours.
class _Room {
  const _Room(this.widths, this.wordSize);

  final List<double> widths;
  final double wordSize;

  static const double _besideAWord = 6;

  /// What a finger needs.
  static const double _least = 48;

  static _Room of(
      BuildContext context, List<String> words, double width, LavkooLook look) {
    final asked = [
      for (final word in words) _widthOf(context, word, look) + 2 * _besideAWord
    ];
    final written = asked.fold(0.0, (sum, one) => sum + one);
    final share = math.min(1.0, width / written);
    final widths = [for (final one in asked) math.max(_least, one * share)];
    final over =
        (width - widths.fold(0.0, (sum, one) => sum + one)) / widths.length;

    return _Room([for (final one in widths) one + over], _Place.word * share);
  }

  static double _widthOf(BuildContext context, String word, LavkooLook look) {
    final text = TextPainter(
      text: TextSpan(
          text: word,
          style: DefaultTextStyle.of(context)
              .style
              .merge(_Place.wordStyle(look, _Place.word, isSelected: true))),
      textDirection: Directionality.of(context),
      textScaler: _Place.scalerOf(context),
      maxLines: 1,
    )..layout();
    final width = text.width;
    text.dispose();
    return width;
  }

  /// From where the bar begins to the middle of a [place].
  double middleOf(int place) =>
      widths.take(place).fold(0.0, (sum, one) => sum + one) + widths[place] / 2;
}

/// The lamp of the chosen tab and the pool of light under it, in which the tab's word stands. The
/// faster it travels, the more it is drawn out.
class _Lamp extends StatelessWidget {
  const _Lamp({required this.look, required this.speed});

  final LavkooLook look;

  /// In points a second.
  final double speed;

  static const double size = 46;

  /// Where its middle is, from the top of the bar.
  static const double middle = 24;

  /// The speed at which it is drawn out as far as it goes.
  static const double _full = 980;

  @override
  Widget build(BuildContext context) {
    final light = look.garden.lampGlow;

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
      child: CustomPaint(
          painter: _LampPainter(look,
              drawnOut: (speed.abs() / _full).clamp(0.0, 1.0))),
    );
  }
}

class _LampPainter extends CustomPainter {
  const _LampPainter(this.look, {required this.drawnOut});

  final LavkooLook look;
  final double drawnOut;

  @override
  void paint(Canvas canvas, Size size) {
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
  bool shouldRepaint(_LampPainter old) =>
      old.look != look || old.drawnOut != drawnOut;
}

class _Place extends StatelessWidget {
  const _Place({
    required this.look,
    required this.icon,
    required this.label,
    required this.wordSize,
    required this.isSelected,
    required this.onTap,
    this.count = 0,
    this.isBasket = false,
    this.way,
  });

  final LavkooLook look;
  final IconData icon;
  final String label;
  final double wordSize;
  final bool isSelected;
  final VoidCallback onTap;
  final int count;

  /// Where a product thrown into the basket lands.
  final bool isBasket;

  /// How far what is in the basket has come towards free delivery, where the shop has it.
  final double? way;

  /// How far under the lamp's middle the mark of a tab lies that is not chosen.
  static const double _lower = 9;

  /// The same with a ring round it, which needs room over the word.
  static const double _lowerInARing = 6;
  static const double _ring = 36;
  static const double _wordRoom = 26;

  /// The size of a word where there is room for all of them.
  static const double word = 13;

  static TextStyle wordStyle(LavkooLook look, double size,
          {required bool isSelected}) =>
      TextStyle(
        color: isSelected ? look.palette.primary : look.garden.secondInk,
        fontSize: size,
        height: 1.25,
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
      );

  static TextScaler scalerOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final time = motion.time(MotionFeature.mobileNav, .7);
    final mark = _mark(time);

    return Semantics(
      button: true,
      selected: isSelected,
      label: [
        label,
        if (count > 0) '$count',
        if (way case final way?)
          way < 1
              ? '${getTranslated('towards_free_delivery', context)} '
                  '${(way * 100).round()}%'
              : getTranslated('you_got_free_delivery', context),
      ].join(', '),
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
              top: _Lamp.middle -
                  _Lamp.size / 2 +
                  (isSelected
                      ? 0
                      : way == null
                          ? _lower
                          : _lowerInARing),
              width: _Lamp.size,
              height: _Lamp.size,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // On the lamp it runs round the lamp itself.
                  if (way case final way?)
                    AnimatedScale(
                      duration: time,
                      curve: LavkooSpring.tight,
                      scale: isSelected ? (_Lamp.size + 11) / _ring : 1,
                      child: LavkooGoalRing(reached: way, size: _ring),
                    ),
                  isBasket ? BasketMark(child: mark) : mark,
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _wordRoom,
              child: _word(context),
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

  Widget _word(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            textScaler: scalerOf(context),
            style: wordStyle(look, wordSize, isSelected: isSelected),
          ),
        ),
      );
}
