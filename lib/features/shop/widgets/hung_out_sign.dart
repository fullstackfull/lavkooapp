import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_hanging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The sign of a shop, hung out into a lane on an iron arm from the wall of its house, with the shop's name in the lane beside it. A lamp
/// is on over it for as long as the shop is open.
class HungOutSign extends StatelessWidget {
  const HungOutSign({
    super.key,
    required this.name,
    required this.mark,
    required this.isFromTheStart,
    required this.onTap,
    this.shut,
  });

  final String name;

  /// The address of its mark. Its first letter stands on the sign without one.
  final String mark;

  /// Whether its house stands on the side the page is read from.
  final bool isFromTheStart;
  final VoidCallback onTap;

  /// What is said of a shop that is shut.
  final String? shut;

  static const double _sign = 100;
  static const double _offTheWall = 34;
  static const double _arm = 26;
  static const double _cords = 24;
  static const Size _place =
      Size(_offTheWall + _sign + 20, _arm + _cords + _sign + 14);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final parts = [_hung(context, look), Expanded(child: _told(context, look))];

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline.all(28),
      label: [name, shut].nonNulls.join(', '),
      child: ExcludeSemantics(
        child: Row(children: isFromTheStart ? parts : [...parts.reversed]),
      ),
    );
  }

  Widget _hung(BuildContext context, LavkooLook look) {
    final isOnTheLeft =
        (Directionality.of(context) == TextDirection.ltr) == isFromTheStart;

    return SizedBox.fromSize(
      size: _place,
      child: CustomPaint(
        painter: _ArmPainter(look.garden.sand,
            at: _arm, holds: _offTheWall + _sign / 2, isOnTheLeft: isOnTheLeft),
        child: Stack(children: [
          Positioned(
            top: _arm,
            left: isOnTheLeft ? _offTheWall : null,
            right: isOnTheLeft ? null : _offTheWall,
            child: LavkooHanging(
              farthest: .05,
              child: CustomPaint(
                painter:
                    CordsPainter(look.garden.sand, drop: _cords + 8, from: .3),
                child: Padding(
                  padding: const EdgeInsets.only(top: _cords),
                  child: _Lit(
                    isLit: shut == null,
                    child: LavkooMedal(
                      size: _sign,
                      isChosen: shut == null,
                      child: LavkooMarkPlate.filled(name: name, mark: mark),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _told(BuildContext context, LavkooLook look) {
    final towardsTheSign =
        isFromTheStart ? beginningOf(context) : endOf(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(isFromTheStart ? 4 : _offTheWall,
          _arm + 18, isFromTheStart ? _offTheWall : 4, 0),
      child: Column(
        crossAxisAlignment:
            isFromTheStart ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Text(name,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: towardsTheSign,
              textDirection: directionOf(name),
              style: tajawalBlack.copyWith(
                  fontSize: 21, height: 1.3, color: look.palette.text)),
          if (shut case final words?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(words,
                  textAlign: towardsTheSign,
                  style: textMedium.copyWith(
                      fontSize: 14, color: look.palette.mutedText)),
            ),
        ],
      ),
    );
  }
}

/// The light of the lamp over the sign, which is out while the shop is shut.
class _Lit extends StatelessWidget {
  const _Lit({required this.isLit, required this.child});

  final bool isLit;
  final Widget child;

  static const double _dim = .55;

  @override
  Widget build(BuildContext context) {
    final glow = LavkooLook.of(context).garden.lampGlow;

    return isLit
        ? DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: glow, blurRadius: 34, spreadRadius: 2)
            ]),
            child: child)
        : Opacity(opacity: _dim, child: child);
  }
}

/// An arm of iron: a plate on the wall, a bar out into the lane with a curl at its end, and the brace that carries it.
class _ArmPainter extends CustomPainter {
  const _ArmPainter(this.color,
      {required this.at, required this.holds, required this.isOnTheLeft});

  final Color color;

  /// How far down the bar is.
  final double at;

  /// How far from the wall the sign hangs.
  final double holds;
  final bool isOnTheLeft;

  static const double _iron = 3;
  static const Size _plate = Size(7, 58);
  static const double _curl = 7;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isOnTheLeft) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final iron = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _iron;
    final end = Offset(holds + 38, at);

    canvas
      ..drawRRect(
          RRect.fromRectAndCorners(
              Rect.fromLTWH(0, at - 12, _plate.width, _plate.height),
              topRight: const Radius.circular(4),
              bottomRight: const Radius.circular(4)),
          Paint()..color = color)
      ..drawLine(Offset(_plate.width, at), end, iron)
      ..drawPath(
          Path()
            ..moveTo(_plate.width, at + 38)
            ..quadraticBezierTo(_plate.width + 4, at + 4, holds - 34, at),
          iron)
      ..drawArc(
          Rect.fromCircle(center: end.translate(0, -_curl), radius: _curl),
          -2.4,
          4,
          false,
          iron);
  }

  @override
  bool shouldRepaint(_ArmPainter old) =>
      old.color != color || old.isOnTheLeft != isOnTheLeft;
}
