import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_hanging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The front of a shop in its street: its name on the board, an awning in its own colour over the window, what it shows in there, and its
/// mark hung out at the side. While the shop is shut the light in the window is out, and a card behind the glass says so.
class ShopFront extends StatelessWidget {
  const ShopFront({
    super.key,
    required this.name,
    required this.cover,
    required this.mark,
    this.isOfficial = false,
    this.shut,
    this.window = 132,
    this.nameSize = 18,
    this.opens = false,
    this.isSmall = false,
  });

  final String name;

  /// The addresses of its cover and its mark. Without them a drawn stage stands in the window, and its first letter on the sign.
  final String cover;
  final String mark;

  /// Only the platform's own store is vouched for by the platform. An approved seller is one who may trade, not a verified one.
  final bool isOfficial;

  /// What the card behind the glass says, where the shop is shut.
  final String? shut;

  /// How high the window is.
  final double window;
  final double nameSize;

  /// Whether the awning is let down in front of the reader, on the page of the shop itself.
  final bool opens;

  /// Whether it is one of a whole street, with a smaller sign and a lower awning.
  final bool isSmall;

  static const double _pillar = 9;
  static const double _sill = 9;
  static const double _over = 5;
  static const double _toTheSign = 12;

  double get _awning => isSmall ? 26 : 34;
  double get _sign => isSmall ? 44 : 58;

  /// What the sign takes of the window, with some air.
  double get _besideTheSign => _toTheSign + _sign + 10;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final isLetDown = opens && motion.moves(MotionFeature.header);

    return DecoratedBox(
      decoration: PaneDecoration.of(look,
          kind: PaneKind.stage,
          outline: const RoundOutline(BorderRadius.vertical(
              top: Radius.circular(24), bottom: Radius.circular(16)))),
      child: LavkooNight(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Board(
              name: name,
              size: nameSize,
              isOfficial: isOfficial,
              air: isSmall ? 12 : 18),
          SizedBox(
            height: window + _sill,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                left: _pillar,
                right: _pillar,
                bottom: _sill,
                child: _Window(
                    name: name,
                    cover: cover,
                    shut: shut,
                    shade: _awning + 26,
                    beside: isSmall ? null : _besideTheSign),
              ),
              Positioned(
                left: -_over,
                right: -_over,
                top: 0,
                height: _awning,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: isLetDown ? .25 : 1, end: 1),
                  duration: isLetDown
                      ? motion.time(MotionFeature.header, 1.8)
                      : Duration.zero,
                  curve: LavkooSpring.soft,
                  builder: (context, down, _) =>
                      ShopAwning(name: name, down: down),
                ),
              ),
              PositionedDirectional(
                end: _pillar + _toTheSign,
                top: _awning - 8,
                child: _HangingSign(name: name, mark: mark, size: _sign),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The awning of a shop, in the two stripes of its own cloth.
class ShopAwning extends StatelessWidget {
  const ShopAwning({super.key, required this.name, this.down = 1, this.height});

  final String name;

  /// How far it is let down, 1 is all the way.
  final double down;

  /// As high as its place where nothing is said.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return CustomPaint(
      size: Size(double.infinity, height ?? double.infinity),
      painter: _AwningPainter(
          cloth: clothOf(look, name),
          rim: look.night.garden.sandBright,
          down: down),
    );
  }

  /// Two stripes of one cloth. A shop always has the same, in the street and on its own page.
  static (Color, Color) clothOf(LavkooLook look, String name) {
    final light = look.experience.light;
    final sand = look.night.garden.sand;
    final cloths = [
      sand,
      light.primary,
      Color.lerp(light.primary, light.surface, .45)!,
      Color.lerp(light.primary, sand, .42)!,
    ];
    final cloth = cloths[seedOf(name) % cloths.length];

    return (cloth, Color.lerp(cloth, light.surface, .8)!);
  }
}

class _Board extends StatelessWidget {
  const _Board(
      {required this.name,
      required this.size,
      required this.isOfficial,
      required this.air});

  final String name;
  final double size;
  final bool isOfficial;

  /// Beside the name.
  final double air;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Container(
      constraints: BoxConstraints(
          minHeight:
              MediaQuery.textScalerOf(context).scale(size) * 1.2 * 2 + 14),
      padding: EdgeInsets.symmetric(horizontal: air, vertical: 7),
      alignment: Alignment.center,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textDirection: directionOf(name),
            style: tajawalBlack.copyWith(
                fontSize: size, height: 1.2, color: look.garden.sandBright),
          ),
        ),
        if (isOfficial) ...[
          const SizedBox(width: 8),
          Icon(Icons.verified_rounded,
              size: size,
              color: look.garden.goodBright,
              semanticLabel: getTranslated('official_store', context)),
        ],
      ]),
    );
  }
}

/// What is seen through the glass, in the shade of the awning.
class _Window extends StatelessWidget {
  const _Window(
      {required this.name,
      required this.cover,
      required this.shut,
      required this.shade,
      required this.beside});

  final String name;
  final String cover;
  final String? shut;

  /// How far down the shade of the awning reaches.
  final double shade;

  /// What the sign takes of it, where a card has room to hang beside the sign.
  final double? beside;

  static const double _lightIsOut = .56;

  @override
  Widget build(BuildContext context) => LavkooWindow(
        outline: RoundOutline.all(9),
        isDimmed: false,
        child: Stack(fit: StackFit.expand, children: [
          cover.trim().isEmpty
              ? LavkooDrawnStage(seed: seedOf(name))
              : CustomImageWidget(image: cover),
          if (shut != null)
            ColoredBox(color: Colors.black.withValues(alpha: _lightIsOut)),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: shade,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99000000), Color(0x00000000)],
                  stops: [.5, 1],
                ),
              ),
            ),
          ),
          if (shut case final words?)
            switch (beside) {
              final beside? => Padding(
                  padding: EdgeInsetsDirectional.only(start: 14, end: beside),
                  child: Align(
                      alignment: const Alignment(0, .5),
                      child: _CardBehindGlass(words)),
                ),
              null => Align(
                  alignment: Alignment.bottomCenter,
                  child: _CardOnTheSill(words)),
            },
        ]),
      );
}

class _CardBehindGlass extends StatelessWidget {
  const _CardBehindGlass(this.words);

  final String words;

  static const double _cords = 20;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final light = look.experience.light;

    return CustomPaint(
      painter: CordsPainter(look.garden.sand, drop: _cords, from: .2),
      child: Container(
        margin: const EdgeInsets.only(top: _cords),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
            color: light.surface, borderRadius: BorderRadius.circular(8)),
        child: Text(words,
            textAlign: TextAlign.center,
            style: textBold.copyWith(
                fontSize: 14, height: 1.4, color: light.text)),
      ),
    );
  }
}

/// The same card where the window is too narrow to hang it in.
class _CardOnTheSill extends StatelessWidget {
  const _CardOnTheSill(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final light = LavkooLook.of(context).experience.light;

    return Container(
      width: double.infinity,
      color: light.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(words,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style:
              textBold.copyWith(fontSize: 13, height: 1.35, color: light.text)),
    );
  }
}

/// The mark of the shop on two cords from its awning.
class _HangingSign extends StatelessWidget {
  const _HangingSign(
      {required this.name, required this.mark, required this.size});

  final String name;
  final String mark;
  final double size;

  static const double _cords = 13;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: CordsPainter(LavkooLook.of(context).garden.sand,
            drop: _cords + 6, from: .28),
        child: Padding(
          padding: const EdgeInsets.only(top: _cords),
          child: LavkooMedal(
            size: size,
            isChosen: true,
            child: LavkooMarkPlate.filled(name: name, mark: mark),
          ),
        ),
      );
}

/// An awning of striped cloth that widens as it comes forward and ends in a row of scallops with a thin bright rim.
class _AwningPainter extends CustomPainter {
  const _AwningPainter(
      {required this.cloth, required this.rim, required this.down});

  final (Color, Color) cloth;
  final Color rim;

  /// How far it is let down, 1 is all the way.
  final double down;

  static const double _stripe = 24;
  static const double _narrower = 7;
  static const double _hanging = .34;

  @override
  void paint(Canvas canvas, Size size) {
    // An odd number, so that it ends as it begins.
    final stripes = (size.width / _stripe / 2).round() * 2 + 1;
    final foot = size.height * down;
    final fold = foot * (1 - _hanging);
    double above(int stripe) =>
        _narrower + (size.width - _narrower * 2) * stripe / stripes;
    double below(int stripe) => size.width * stripe / stripes;
    final rims = Path()..moveTo(0, fold);

    for (var stripe = 0; stripe < stripes; stripe++) {
      final left = below(stripe), right = below(stripe + 1);
      final hem = Radius.elliptical((right - left) / 2, foot - fold);
      canvas.drawPath(
        Path()
          ..moveTo(above(stripe), 0)
          ..lineTo(above(stripe + 1), 0)
          ..lineTo(right, fold)
          ..arcToPoint(Offset(left, fold), radius: hem)
          ..close(),
        Paint()..color = stripe.isEven ? cloth.$1 : cloth.$2,
      );
      rims.arcToPoint(Offset(right, fold), radius: hem, clockwise: false);
    }

    final whole = Rect.fromLTWH(0, 0, size.width, math.max(foot, 1));
    canvas
      ..save()
      ..clipPath(Path()
        ..moveTo(_narrower, 0)
        ..lineTo(size.width - _narrower, 0)
        ..lineTo(size.width, fold)
        ..lineTo(size.width, foot)
        ..lineTo(0, foot)
        ..lineTo(0, fold)
        ..close())
      ..drawRect(
          Rect.fromLTWH(0, 0, size.width, fold),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x59000000), Color(0x00000000), Color(0x26FFFFFF)],
              stops: [0, .55, 1],
            ).createShader(whole))
      ..restore()
      ..drawPath(
          rims,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = rim);
  }

  @override
  bool shouldRepaint(_AwningPainter old) =>
      old.cloth != cloth || old.rim != rim || old.down != down;
}
