import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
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

  /// How high the highest of [names] is where each stands on [exactLines] in [width] and none of its words is broken.
  static double highestOf(BuildContext context, Iterable<String> names,
      {required TextStyle style, required double width, int? maxLines}) {
    var highest = 0.0;
    for (final name in names) {
      final words = TextPainter(
        text: TextSpan(
            text: name, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        strutStyle: exactLines(style),
        maxLines: maxLines,
      )..layout();
      final share = LavkooWholeWords.shareOf(words.minIntrinsicWidth, width);
      words.layout(maxWidth: width / share);
      highest = math.max(highest, words.height * share);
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
          LavkooWholeWords(Text(
            name,
            maxLines: _nameLines,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            strutStyle: exactLines(_nameStyle),
            style: _nameStyle.copyWith(
                color: isChosen ? look.garden.sandText : look.garden.secondInk),
          )),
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

/// Arches in rows, as many beside each other as have room and all of one width.
class LavkooArches extends StatelessWidget {
  const LavkooArches({
    super.key,
    required this.count,
    required this.arch,
    this.least = 98,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final int count;
  final Widget Function(int index, double width) arch;

  /// The narrowest an arch is before there is one fewer beside it.
  final double least;
  final EdgeInsetsGeometry padding;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: LayoutBuilder(builder: (context, box) {
          final columns = math.max(2, (box.maxWidth + _gap) ~/ (least + _gap));
          final width =
              ((box.maxWidth - _gap * (columns - 1)) / columns).floorToDouble();

          return Wrap(
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (var index = 0; index < count; index++) arch(index, width),
            ],
          );
        }),
      );
}

/// Arches in one row that is swiped.
class LavkooArchRow extends StatelessWidget {
  const LavkooArchRow({
    super.key,
    required this.count,
    required this.arch,
    this.controller,
    this.width = 92,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  /// The same row while what stands in it is on its way.
  static Widget bones({double width = 92, int count = 5}) => LavkooBones(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (var at = 0; at < count; at++)
              Padding(
                padding: EdgeInsetsDirectional.only(start: at > 0 ? _gap : 0),
                child: Column(children: [
                  LavkooBone(
                      width: width,
                      height: width * LavkooArch._rise,
                      outline: NicheOutline(foot: width * .2)),
                  const SizedBox(height: 11),
                  LavkooBone(width: width * .6, height: 12),
                  const SizedBox(height: 11),
                ]),
              ),
          ]),
        ),
      );

  final int count;
  final Widget Function(int index, double width) arch;
  final ScrollController? controller;
  final double width;
  final EdgeInsetsGeometry padding;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: padding,
        clipBehavior: Clip.none,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var index = 0; index < count; index++)
            Padding(
              padding: EdgeInsetsDirectional.only(start: index > 0 ? _gap : 0),
              child: arch(index, width),
            ),
        ]),
      );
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
