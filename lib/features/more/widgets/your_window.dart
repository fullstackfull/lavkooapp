import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/garden_glow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A shop window in the street at night with nearly nothing in it yet, and a sign that says whose it could be.
class YourWindow extends StatelessWidget {
  const YourWindow({super.key});

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return LavkooStage(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(children: [
        SizedBox(
          width: 132,
          height: 34,
          child: CustomPaint(painter: _ChainsPainter(night.garden.sand)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
              gradient: night.garden.lamp,
              borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 11, 26, 9),
            child: Text(getTranslated('your_shop_here', context)!,
                style: tajawalBlack.copyWith(
                    fontSize: 22, height: 1.25, color: night.garden.lampInk)),
          ),
        ),
        const SizedBox(height: 18),
        CustomPaint(
          painter: _WindowPainter(night, Directionality.of(context)),
          child: const SizedBox(
            width: 232,
            height: 208,
            child: Align(
              alignment: Alignment(0, .7),
              child: LavkooStill(LavkooScene.shelf, size: 150, hasHalo: false),
            ),
          ),
        ),
        SizedBox(
          width: 268,
          height: 7,
          child: ColoredBox(color: night.garden.sand),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class _ChainsPainter extends CustomPainter {
  const _ChainsPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final chain = Paint()
      ..color = colour
      ..strokeWidth = 1.6;
    for (final across in [16.0, size.width - 16]) {
      canvas.drawLine(Offset(across, 0), Offset(across, size.height), chain);
    }
  }

  @override
  bool shouldRepaint(_ChainsPainter old) => old.colour != colour;
}

class _WindowPainter extends CustomPainter {
  const _WindowPainter(this.night, this.direction);

  final LavkooLook night;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final garden = night.garden;
    final box = Offset.zero & size;
    final window = const NicheOutline(foot: 0).pathOf(box, direction);

    canvas
      ..save()
      ..clipPath(window)
      ..drawRect(box, Paint()..color = garden.lampInk);
    paintGardenGlow(canvas, box.bottomCenter.translate(0, -30), size.width * .9,
        1, garden.sandBright);
    canvas
      ..restore()
      ..drawPath(
          window,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = garden.sandBright);
  }

  @override
  bool shouldRepaint(_WindowPainter old) =>
      old.night != night || old.direction != direction;
}
