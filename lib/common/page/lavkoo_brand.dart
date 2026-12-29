import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A way into a brand: its mark on a plate in a pane, and its name under it.
class LavkooBrand extends StatelessWidget {
  const LavkooBrand({
    super.key,
    required this.name,
    required this.mark,
    required this.onTap,
  });

  final String name;

  /// The address of its mark. Without one the plate shows the first letter of its name.
  final String? mark;
  final VoidCallback onTap;

  static const double _air = 8;
  static const double _plate = 78;
  static const double _aboveName = 10;
  static const double _underName = 12;

  static TextStyle get _nameStyle =>
      textBold.copyWith(fontSize: 14, height: 1.3);

  /// What a pane of [width] needs under any of [names].
  static double heightOf(BuildContext context, double width,
          {required Iterable<String> names}) =>
      _air +
      _plate +
      _aboveName +
      _underName +
      LavkooArch.highestOf(context, names,
          style: _nameStyle, width: width - _air * 2);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(_air, _air, _air, _underName),
      child: Column(children: [
        SizedBox(
          height: _plate,
          child: LavkooWindow(
            outline:
                RoundOutline.all((look.shape.radiusCard - _air).clamp(4, 24)),
            child: LavkooMarkPlate(name: name, mark: mark, air: 14),
          ),
        ),
        const SizedBox(height: _aboveName),
        LavkooWholeWords(Text(name,
            textAlign: TextAlign.center,
            textDirection: directionOf(name),
            strutStyle: exactLines(_nameStyle),
            style: _nameStyle.copyWith(color: look.palette.text))),
      ]),
    );
  }
}

/// A mark whole on a plate of ivory, where any mark can be read, or the name's first letter.
class LavkooMarkPlate extends StatelessWidget {
  const LavkooMarkPlate({
    super.key,
    required this.name,
    required this.mark,
    this.air = 10,
  }) : _fit = BoxFit.contain;

  /// The mark of a shop, which is as wide as it is high and fills its plate.
  const LavkooMarkPlate.filled({
    super.key,
    required this.name,
    required this.mark,
  })  : air = 0,
        _fit = BoxFit.cover;

  final String name;
  final String? mark;

  /// Between the mark and the edge of its plate.
  final double air;
  final BoxFit _fit;

  static const Color ivory = Color(0xFFFFFDF7);

  @override
  Widget build(BuildContext context) => (mark ?? '').trim().isEmpty
      ? LavkooLetter(name)
      : ColoredBox(
          color: ivory,
          child: Padding(
            padding: EdgeInsets.all(air),
            child: LavkooPictureOrLetter(name: name, picture: mark, fit: _fit),
          ),
        );
}
