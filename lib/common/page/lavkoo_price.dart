import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a thing costs now, what it cost before and how much is taken off it, in this order and on
/// one line where there is room for it.
class LavkooPrice extends StatelessWidget {
  const LavkooPrice(
    this.written, {
    super.key,
    this.former,
    this.saving,
    this.size = 20,
    this.color,
    this.isCentred = false,
  });

  /// As the money writer wrote it.
  final String written;
  final String? former;

  /// As [LavkooSaving.written] writes it.
  final String? saving;
  final double size;
  final Color? color;
  final bool isCentred;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Wrap(
      alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LavkooMoney(written, size: size, color: color ?? look.palette.primary),
        if (former case final former?) LavkooFormerPrice(former),
        if (saving case final saving?) LavkooSaving(saving),
      ],
    );
  }
}

/// A price that no longer holds.
class LavkooFormerPrice extends StatelessWidget {
  const LavkooFormerPrice(this.written, {super.key, this.size = 13});

  final String written;
  final double size;

  @override
  Widget build(BuildContext context) => CrossedOutText(
        written,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textRegular.copyWith(
            fontSize: size,
            height: 1.3,
            color: LavkooLook.of(context).palette.mutedText),
      );
}

/// How much is taken off a price: written in one way and drawn in one colour wherever it stands.
class LavkooSaving extends StatelessWidget {
  const LavkooSaving(this.saving, {super.key, this.corners});

  final String saving;

  /// The theme's own for its badges where nothing is said.
  final BorderRadius? corners;

  /// The sign before the number, in every language.
  static String written(num percent) => '−$percent%';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final (ground, ink) = coloursOf(look, look.palette.highlight,
        ink: look.experience.light.text);

    return LavkooTag(
      saving,
      color: ground,
      ink: ink,
      corners: corners ??
          BorderRadius.circular(
              look.components.badge == LookBadge.pill ? 99 : 8),
    );
  }

  /// The ground and the ink of a mark of [colour]: mixed into white where the theme's marks are
  /// soft, the same as on the website.
  static (Color, Color) coloursOf(LavkooLook look, Color colour,
          {required Color ink}) =>
      look.components.badge == LookBadge.soft
          ? (
              Color.lerp(Colors.white, colour, .34)!,
              look.experience.light.text,
            )
          : (colour, ink);
}

/// A word or a number on a small plate of its own.
class LavkooTag extends StatelessWidget {
  const LavkooTag(
    this.text, {
    super.key,
    required this.color,
    required this.ink,
    this.corners = const BorderRadius.all(Radius.circular(99)),
  });

  final String text;
  final Color color;
  final Color ink;
  final BorderRadius corners;

  /// "−15%" and "#1" are read from the left in every language, with the sign before the number.
  static final RegExp _isANumber = RegExp(r'^[#−\d%]+$');

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: corners),
        child: Text(
          text,
          maxLines: 1,
          textDirection: _isANumber.hasMatch(text) ? TextDirection.ltr : null,
          style: textBold.copyWith(fontSize: 13, height: 1.3, color: ink),
        ),
      );
}
