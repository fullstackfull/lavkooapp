import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A way into a part of the shop: its photograph in a niche, and its name under it.
class LavkooArch extends StatelessWidget {
  const LavkooArch({
    super.key,
    required this.name,
    required this.picture,
    required this.onTap,
    this.width = 96,
    this.note,
    this.isChosen = false,
    this.fit = BoxFit.cover,
  });

  final String name;

  /// The address of its photograph. Without one the niche shows the first letter of its name.
  final String? picture;
  final VoidCallback? onTap;
  final double width;

  /// A quieter line under the name.
  final String? note;
  final bool isChosen;
  final BoxFit fit;

  /// The niche of the garden is a quarter higher than it is wide.
  static const double _rise = 1.24;
  static const double _nameLine = 1.3;
  static const double _noteSize = 13;
  static const int _nameLines = 2;

  static TextStyle get _nameStyle =>
      textBold.copyWith(fontSize: 13, height: _nameLine);

  /// What an arch of [width] needs under any of [names], with the letters at the size the reader
  /// asked for.
  static double heightOf(BuildContext context, double width,
      {required Iterable<String> names, bool hasNote = false}) {
    final scaler = MediaQuery.textScalerOf(context);

    return width * _rise +
        8 +
        highestOf(context, names,
            style: _nameStyle, width: width, maxLines: _nameLines) +
        (hasNote ? scaler.scale(_noteSize) * _nameLine : 0);
  }

  /// How high the highest of [names] is where each has [width] to stand in.
  static double highestOf(BuildContext context, Iterable<String> names,
      {required TextStyle style, required double width, int? maxLines}) {
    var highest = 0.0;
    for (final name in names) {
      final words = TextPainter(
        text: TextSpan(
            text: name, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      )..layout(maxWidth: width);
      highest = math.max(highest, words.height);
      words.dispose();
    }

    return highest;
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: onTap,
      isSelected: isChosen ? true : null,
      outline: RoundOutline.all(width * .24),
      gives: .95,
      child: SizedBox(
        width: width,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LavkooNiche(
            width: width,
            height: width * _rise,
            isChosen: isChosen,
            child:
                LavkooPictureOrLetter(name: name, picture: picture, fit: fit),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: _nameLines,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: _nameStyle.copyWith(
                color: isChosen ? look.garden.sandText : look.garden.secondInk),
          ),
          if (note case final note?)
            Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  fontSize: _noteSize,
                  height: _nameLine,
                  color: look.palette.mutedText),
            ),
        ]),
      ),
    );
  }
}

/// A photograph, or the first letter of what it is of on a small lit stage where there is none.
class LavkooPictureOrLetter extends StatelessWidget {
  const LavkooPictureOrLetter({
    super.key,
    required this.name,
    required this.picture,
    this.fit = BoxFit.cover,
  });

  final String name;
  final String? picture;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => switch (picture?.trim()) {
        null || '' => LavkooLetter(name),
        final picture => ExcludeSemantics(
            child: CustomImageWidget(
              image: picture,
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              meanwhile:
                  const LavkooBone(outline: RoundOutline(BorderRadius.zero)),
              instead: LavkooLetter(name),
            ),
          ),
      };
}

/// The first letter of a name on a small stage.
class LavkooLetter extends StatelessWidget {
  const LavkooLetter(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final letter = name.trim().characters.firstOrNull ?? '';

    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: PaneDecoration.stageOf(look)),
        child: Stack(fit: StackFit.expand, children: [
          const LavkooStageLight(light: StageLight(at: .5, floor: .78)),
          Center(
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: .5,
              child: FittedBox(
                child: Text(letter.toUpperCase(),
                    style: textBold.copyWith(
                        fontSize: 40,
                        height: 1.2,
                        color: look.night.garden.sandText)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
