import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One way of delivery, drawn as the road it is: its van waits at the shop, and drives to the door once the way is chosen.
class WayToTheDoor extends StatelessWidget {
  const WayToTheDoor(this.way,
      {super.key, required this.isChosen, required this.onTap});

  final ShippingMethodModel way;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final outline = RoundOutline(look.innerCorners);

    return LavkooPress(
      outline: outline,
      isSelected: isChosen,
      onTap: () {
        LavkooTouch.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: motion.duration * .6,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: isChosen ? look.garden.strongFill : look.garden.fill,
          borderRadius: look.innerCorners,
          border: Border.all(
              color: isChosen ? look.garden.sand : look.garden.line,
              width: isChosen ? 1.8 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _named(context, look),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(end: isChosen ? 1 : 0),
            duration: motion.moves(MotionFeature.addToCart)
                ? motion.time(MotionFeature.addToCart, isChosen ? 3 : 1.5)
                : Duration.zero,
            curve: Curves.easeInOutCubic,
            builder: (context, driven, _) => CustomPaint(
              size: const Size(double.infinity, _Road.height),
              painter: _Road(driven,
                  garden: look.garden, direction: Directionality.of(context)),
            ),
          ),
          if (way.duration case final duration? when duration.isNotEmpty) ...[
            const SizedBox(height: 4),
            // As the shop wrote it, in whatever language that was.
            Text(keptApart(duration),
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.5, color: look.palette.mutedText)),
          ],
        ]),
      ),
    );
  }

  /// The price is as wide as it is written, up to half of the card.
  Widget _named(BuildContext context, LavkooLook look) => LayoutBuilder(
      builder: (context, room) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(way.title ?? '',
                    style: textBold.copyWith(
                        fontSize: 15.5, height: 1.4, color: look.palette.text)),
              ),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: room.maxWidth / 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.topEnd,
                  child: way.cost == 0
                      ? Text(getTranslated('free', context)!,
                          style: tajawalHeavy.copyWith(
                              fontSize: 17,
                              height: 1.4,
                              color: look.garden.sandText))
                      : LavkooMoney(
                          PriceConverter.convertPrice(context, way.cost),
                          size: 21,
                          color: look.palette.text),
                ),
              ),
            ],
          ));
}

/// The ground from the shop to the door, dotted as far as it is not driven yet.
class _Road extends CustomPainter {
  const _Road(this.driven, {required this.garden, required this.direction});

  final double driven;
  final GardenColors garden;
  final TextDirection direction;

  static const double height = 40;
  static const double _ground = height - 5;
  static const Size _van = Size(38, 22);
  static const Size _door = Size(21, 32);
  static const double _wheel = 4.2;
  static const double _dotsApart = 8;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final doorAt = size.width - _door.width - 3;
    final front =
        _van.width + (doorAt - 10 - _van.width) * driven.clamp(0.0, 1.0);

    _drawGround(canvas, front, size.width);
    _drawDoor(canvas, doorAt);
    _drawVan(canvas, front - _van.width);
  }

  void _drawGround(Canvas canvas, double front, double end) {
    final dot = Paint()..color = garden.rest;
    for (var x = front + 8; x < end; x += _dotsApart) {
      canvas.drawCircle(Offset(x, _ground), 1.3, dot);
    }
    if (front > _van.width) {
      canvas.drawLine(
          const Offset(2, _ground),
          Offset(front, _ground),
          Paint()
            ..color = garden.sand
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round);
    }
  }

  void _drawDoor(Canvas canvas, double left) {
    final frame =
        Rect.fromLTWH(left, _ground - _door.height, _door.width, _door.height);
    final arch = RRect.fromRectAndCorners(frame,
        topLeft: Radius.circular(_door.width / 2),
        topRight: Radius.circular(_door.width / 2));
    final open = ((driven - .82) / .18).clamp(0.0, 1.0);

    canvas
      ..drawRRect(
          arch,
          Paint()
            ..color =
                Color.lerp(garden.fill, garden.lampCard.colors.first, open)!)
      ..drawRRect(
          arch,
          Paint()
            ..color = Color.lerp(garden.rest, garden.sand, open)!
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8)
      ..drawCircle(frame.centerLeft + const Offset(5, 4), 1.5,
          Paint()..color = garden.sand);
  }

  void _drawVan(Canvas canvas, double left) {
    final top = _ground - _wheel - _van.height + 4;
    final body = Path()
      ..addRRect(RRect.fromLTRBR(
          left, top, left + 24, top + 18, const Radius.circular(3)))
      ..addPath(
          Path()
            ..moveTo(25.5, 5)
            ..lineTo(32, 5)
            ..lineTo(38, 11.5)
            ..lineTo(38, 18)
            ..lineTo(25.5, 18)
            ..close(),
          Offset(left, top));
    canvas.drawPath(body, Paint()..color = garden.good);
    canvas.drawPath(
        (Path()
              ..moveTo(28, 7.2)
              ..lineTo(31.2, 7.2)
              ..lineTo(34.8, 11.4)
              ..lineTo(28, 11.4)
              ..close())
            .shift(Offset(left, top)),
        Paint()..color = garden.lampCard.colors.first);
    for (final wheel in const [8.0, 31.0]) {
      final at = Offset(left + wheel, _ground - _wheel);
      canvas
        ..drawCircle(at, _wheel, Paint()..color = garden.lampCardInk)
        ..drawCircle(at, _wheel * .42, Paint()..color = garden.sand);
    }
  }

  @override
  bool shouldRepaint(_Road old) =>
      old.driven != driven ||
      old.garden != garden ||
      old.direction != direction;
}
