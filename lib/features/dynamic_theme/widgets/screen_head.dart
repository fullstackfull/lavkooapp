import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Tells the section that stands first over a screen of the app that it is the head of the page, and what the page says of itself there.
class HeadOfThePage extends InheritedWidget {
  const HeadOfThePage({
    super.key,
    required this.name,
    required this.height,
    required this.behind,
    this.note,
    required super.child,
  });

  /// What the page is called, or null where the heading of the section is its name, in whatever words.
  final String? name;

  /// How high the head stands under the header.
  final double height;

  /// What stands under the name of the page, whoever wrote the heading.
  final String? note;

  /// How high the header is that lies over it.
  final double behind;

  static HeadOfThePage? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeadOfThePage>();

  @override
  bool updateShouldNotify(HeadOfThePage old) =>
      old.name != name ||
      old.note != note ||
      old.height != height ||
      old.behind != behind;
}

/// The picture a merchant put over a screen of the app with a heading on it. It is no banner in the page but the light the page begins in:
/// it lies behind the header up to the edge of the glass and goes out above the name of the page.
class ScreenHead extends StatelessWidget {
  const ScreenHead({
    super.key,
    required this.page,
    required this.card,
    required this.picture,
    required this.height,
    this.isAtTheEnd = false,
  });

  final HeadOfThePage page;
  final ThemeCard card;
  final Widget picture;

  final double height;

  /// Whether its merchant moved the words to the far side.
  final bool isAtTheEnd;

  /// How high a head stands whose merchant made it a banner [asABanner] high: a good part of that lies behind the header.
  static double heightOf(int asABanner) => asABanner.clamp(120, 420) * .7;

  /// How far its name lies under the header, at least.
  static double wayOfTheName(double height) => math.max(30, height - 56);

  /// How far evening falls over a picture that is mostly light: a merchant chose it for the day.
  static const double _evening = .36;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return SectionPart(
      child: LavkooEmergingPicture(
        height: height,
        behind: page.behind,
        underTheHeader: look.isDark ? const (.24, .6) : const (.3, .7),
        free: 56,
        under: 14,
        fades: 84,
        picture: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
              color: look.isDark
                  ? look.palette.background.withValues(alpha: _evening)
                  : null),
          child: picture,
        ),
        words: _words(look),
      ),
    );
  }

  Widget _words(LavkooLook look) {
    final heading = card.title!;
    final name = page.name ?? heading;
    final eyebrow = name == heading ? card.eyebrow : heading;
    final aligned = isAtTheEnd ? TextAlign.end : TextAlign.start;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            isAtTheEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (eyebrow != null)
            Text(eyebrow,
                textDirection: directionOf(eyebrow),
                textAlign: aligned,
                style: textBold.copyWith(
                    fontSize: 14, height: 1.5, color: look.garden.sandText)),
          Semantics(
              header: true,
              child: LavkooHeadline(name, size: 34, textAlign: aligned)),
          for (final note in [page.note, card.subtitle].nonNulls)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(note,
                  textDirection: directionOf(note),
                  textAlign: aligned,
                  style: textRegular.copyWith(
                      fontSize: 14, height: 1.6, color: look.garden.secondInk)),
            ),
        ],
      ),
    );
  }
}
