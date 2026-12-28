import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// A photograph to the edge of its tile that goes out into the night, and the words of the tile under
/// it, where they are read under any photograph and in both lights.
///
/// It is as large as the place it is given.
class LavkooPhotoTile extends StatelessWidget {
  const LavkooPhotoTile({
    super.key,
    required this.photo,
    required this.words,
    this.outline,
    this.padding = const EdgeInsets.all(14),
    this.atStart,
    this.atEnd,
    this.onTap,
    this.label,
  });

  final Widget photo;

  /// Drawn after dark, whatever the page wears.
  final Widget words;

  /// The theme's own card where nothing is said.
  final PaneOutline? outline;
  final EdgeInsetsGeometry padding;

  /// What lies in the two upper corners: a mark, and a round button.
  final Widget? atStart;
  final Widget? atEnd;
  final VoidCallback? onTap;

  /// What a screen reader calls it, in place of the words inside.
  final String? label;

  static const Color _night = LavkooEmergingPicture.night;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shape = outline ?? RoundOutline(look.cardCorners);
    final tile = DecoratedBox(
      decoration: PaneDecoration(
        outline: shape,
        fill: const LinearGradient(colors: [_night, _night]),
        lineWidth: 0,
        shade: PaneDecoration.paneShade(look),
      ),
      child: LavkooWindow(
        outline: shape,
        isDimmed: false,
        child: LavkooNight(
          child: Stack(fit: StackFit.expand, children: [
            LavkooEmergingPicture(
              ground: _night,
              fades: LavkooEmergingPicture.onATile,
              picture: photo,
              words: Padding(padding: padding, child: words),
            ),
            if (atStart case final mark?)
              PositionedDirectional(top: 0, start: 0, child: mark),
            if (atEnd case final button?)
              PositionedDirectional(top: 0, end: 0, child: button),
          ]),
        ),
      ),
    );

    return onTap == null
        ? tile
        : LavkooPress(onTap: onTap, outline: shape, label: label, child: tile);
  }
}
