import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/theme_toggle.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The shop by day beside the shop by night, both in small: the one that is on stands under the lamp, and a touch lights the other.
class DayOrNight extends StatelessWidget {
  const DayOrNight({super.key});

  @override
  Widget build(BuildContext context) => ThemeToggle(
        builder: (isDark, toggle) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
          child: Row(children: [
            Expanded(
                child: _Shop(
                    brightness: Brightness.light,
                    icon: Icons.light_mode_outlined,
                    name: 'light_mode',
                    isOn: !isDark,
                    onTap: isDark ? toggle : null)),
            const SizedBox(width: 14),
            Expanded(
                child: _Shop(
                    brightness: Brightness.dark,
                    icon: Icons.dark_mode_outlined,
                    name: 'dark_mode',
                    isOn: isDark,
                    onTap: isDark ? null : toggle)),
          ]),
        ),
      );
}

class _Shop extends StatelessWidget {
  const _Shop(
      {required this.brightness,
      required this.icon,
      required this.name,
      required this.isOn,
      required this.onTap});

  final Brightness brightness;
  final IconData icon;

  /// A key of the language files.
  final String name;
  final bool isOn;

  /// Given the place the new light spreads from.
  final ValueChanged<BuildContext>? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      button: true,
      selected: isOn,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : () => onTap!(context),
        child: Column(children: [
          AnimatedContainer(
            duration: LavkooMotion.of(context).duration,
            height: 212,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                  color: isOn ? look.garden.sand : look.garden.line,
                  width: isOn ? 2.4 : 1.2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: CustomPaint(
                size: Size.infinite,
                painter: _ShopPainter(look.copyWith(brightness: brightness),
                    beginsRight:
                        Directionality.of(context) == TextDirection.rtl),
              ),
            ),
          ),
          const SizedBox(height: 11),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(isOn ? Icons.check_rounded : icon,
                size: 20,
                color: isOn ? look.garden.sandText : look.palette.mutedText),
            const SizedBox(width: 7),
            Flexible(
              child: Text(getTranslated(name, context)!,
                  style: (isOn ? textBold : textMedium)
                      .copyWith(fontSize: 15, color: look.palette.text)),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// A page of the shop as the eye keeps it: the night it opens with, three niches, and the lamp to press.
class _ShopPainter extends CustomPainter {
  const _ShopPainter(this.look, {required this.beginsRight});

  final LavkooLook look;
  final bool beginsRight;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Offset.zero & size;
    if (beginsRight) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.drawRect(page, Paint()..color = look.palette.background);

    final gap = size.width * .07;
    final wide = size.width - gap * 2;
    void block(Rect rect, double corner, Color color) => canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(corner)),
        Paint()..color = color);
    void words(double x, double y, double width, Color color,
            [double height = 5]) =>
        block(Rect.fromLTWH(x, y, width, height), height / 2, color);

    final stage = Rect.fromLTWH(gap, gap, wide, size.height * .38);
    final night = look.night;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(stage, const Radius.circular(12)));
    canvas.drawRect(stage, Paint()..color = night.palette.surface);
    final light = Offset(stage.right - wide * .24, stage.top + wide * .2);
    canvas.drawCircle(
        light,
        wide * .42,
        Paint()
          ..shader = RadialGradient(colors: [
            night.garden.lampGlow,
            night.garden.lampGlow.withValues(alpha: 0)
          ]).createShader(Rect.fromCircle(center: light, radius: wide * .42)));
    canvas.restore();
    words(
        stage.left + 10, stage.bottom - 27, wide * .44, night.palette.text, 7);
    words(
        stage.left + 10, stage.bottom - 14, wide * .3, night.garden.secondInk);

    final niche = Size((wide - gap * 2) / 3, size.height * .27);
    final top = stage.bottom + gap;
    for (var place = 0; place < 3; place++) {
      final at = Offset(gap + place * (niche.width + gap), top);
      canvas.drawPath(
          const NicheOutline().pathOf(at & niche, TextDirection.ltr),
          Paint()..color = look.garden.strongFill);
      words(at.dx, at.dy + niche.height + 6, niche.width * .74,
          look.palette.text, 4);
    }

    final button = Rect.fromLTWH(
        gap, size.height - gap - size.height * .105, wide, size.height * .105);
    canvas.drawRRect(
        RRect.fromRectAndRadius(button, Radius.circular(button.height / 2)),
        Paint()..shader = look.garden.lamp.createShader(button));
  }

  @override
  bool shouldRepaint(_ShopPainter old) =>
      old.look != look || old.beginsRight != beginsRight;
}
