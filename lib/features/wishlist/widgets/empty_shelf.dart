import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A shelf nothing stands on yet but one of LAVKOO's objects, between two empty niches, and what is
/// to be said of it.
class EmptyShelf extends StatelessWidget {
  const EmptyShelf(
      {super.key,
      required this.scene,
      required this.title,
      this.note,
      this.action});

  final LavkooScene scene;
  final String title;
  final String? note;
  final Widget? action;

  static const double _object = 168;
  static const Size _niche = Size(118, 148);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(children: [
      const SizedBox(height: 28),
      SizedBox(
        height: 196,
        child: Stack(alignment: Alignment.bottomCenter, children: [
          const LavkooBoard(),
          for (final side in const [-1.0, 1.0])
            Align(
              alignment: Alignment(side * 1.28, 1),
              child: Padding(
                padding: const EdgeInsets.only(bottom: LavkooBoard.top),
                child: SizedBox.fromSize(
                    size: _niche,
                    child: DecoratedBox(
                        decoration: PaneDecoration.of(look,
                            kind: PaneKind.inset,
                            outline: const NicheOutline()))),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: LavkooBoard.top - 14),
            child: LavkooStill(scene, size: _object, hasHalo: true),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 12),
        child: Column(children: [
          LavkooEvenLines(Text(title,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 23, height: 1.4, color: look.palette.text))),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LavkooEvenLines(Text(note,
                  textAlign: TextAlign.center,
                  style: textRegular.copyWith(
                      fontSize: 15,
                      height: 1.6,
                      color: look.palette.mutedText))),
            ),
          if (action case final action?)
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: action),
            ),
        ]),
      ),
    ]);
  }
}
