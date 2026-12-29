import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where there is nothing to show: one of LAVKOO's objects in its own light, what is so, and what
/// can be done about it.
class LavkooEmpty extends StatelessWidget {
  const LavkooEmpty({
    super.key,
    required this.scene,
    required this.title,
    this.note,
    this.action,
    this.size = 176,
    this.place,
    this.padding = const EdgeInsets.all(24),
  });

  final LavkooScene scene;
  final String title;
  final String? note;

  /// The way on, such as a button that leads to the shop.
  final Widget? action;

  /// Where the object stands, in place of the bare halo around it.
  final Widget Function(Widget object)? place;

  /// How large the object is. It gives way where there is little room.
  final double size;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: padding,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        place?.call(LavkooStill(scene, size: size)) ??
            LavkooStill(scene, size: size, hasHalo: true),
        SizedBox(height: place == null ? 14 : 24),
        LavkooEvenLines(Text(title,
            textAlign: TextAlign.center,
            style: tajawalBlack.copyWith(
                fontSize: note == null ? 18 : 23,
                height: 1.4,
                color: palette.text))),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: LavkooEvenLines(Text(note,
                  textAlign: TextAlign.center,
                  style: textRegular.copyWith(
                      fontSize: 15, height: 1.6, color: palette.mutedText))),
            ),
          ),
        if (action case final action?)
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: action,
            ),
          ),
      ]),
    );
  }
}
