import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shade_under_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// A photograph to the edge of its tile, and the night that rises over its foot under the words of
/// the tile, where they are read over any photograph and in both lights.
///
/// It is as large as the place it is given.
class LavkooPhotoTile extends StatelessWidget {
  const LavkooPhotoTile({
    super.key,
    required this.photo,
    required this.words,
    this.photoRatio,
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

  /// Its width for its height, where the photograph is to be seen whole at the head of a tile that
  /// is higher; the night goes on below it.
  final double? photoRatio;

  /// The theme's own card where nothing is said.
  final PaneOutline? outline;
  final EdgeInsetsGeometry padding;

  /// What lies in the two upper corners: a mark, and a round button.
  final Widget? atStart;
  final Widget? atEnd;
  final VoidCallback? onTap;

  /// What a screen reader calls it, in place of the words inside.
  final String? label;

  static const Color night = ShadeUnderWords.night;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shape = outline ?? RoundOutline(look.cardCorners);
    final tile = DecoratedBox(
      decoration: PaneDecoration(
        outline: shape,
        fill: const LinearGradient(colors: [night, night]),
        lineWidth: 0,
        shade: PaneDecoration.paneShade(look),
      ),
      child: LavkooWindow(
        outline: shape,
        isDimmed: false,
        child: Stack(fit: StackFit.expand, children: [
          switch (photoRatio) {
            null => photo,
            final ratio => _AtTheHead(ratio: ratio, photo: photo),
          },
          LavkooNight(
            child: Stack(children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: ShadeUnderWords(
                  takesRoom: false,
                  child: Padding(padding: padding, child: words),
                ),
              ),
              if (atStart case final mark?)
                PositionedDirectional(top: 0, start: 0, child: mark),
              if (atEnd case final button?)
                PositionedDirectional(top: 0, end: 0, child: button),
            ]),
          ),
        ]),
      ),
    );

    return onTap == null
        ? tile
        : LavkooPress(onTap: onTap, outline: shape, label: label, child: tile);
  }
}

/// The whole photograph at the head of a tile, going out into the night below it.
class _AtTheHead extends StatelessWidget {
  const _AtTheHead({required this.ratio, required this.photo});

  final double ratio;
  final Widget photo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, tile) {
          final height = tile.maxWidth / ratio;

          return Stack(children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: height < tile.maxHeight ? height : tile.maxHeight,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      LavkooPhotoTile.night.withValues(alpha: 0),
                      LavkooPhotoTile.night.withValues(alpha: 0),
                      LavkooPhotoTile.night,
                    ],
                    stops: [0, height < tile.maxHeight ? .62 : .9, 1],
                  ),
                ),
                child: photo,
              ),
            ),
          ]);
        },
      );
}
