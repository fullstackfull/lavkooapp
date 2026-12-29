import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The heavy words that lead a stage or a page: as large as they fit into [maxLines] lines, and no
/// larger than [size].
class LavkooHeadline extends StatelessWidget {
  const LavkooHeadline(
    this.words, {
    super.key,
    this.size = 40,
    this.least = 24,
    this.maxLines = 2,
    this.color,
    this.textAlign,
  });

  final String words;
  final double size;

  /// The smallest they are written; longer ones than fit then end in dots.
  final double least;
  final int maxLines;
  final Color? color;
  final TextAlign? textAlign;

  static const double _step = 3;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final direction = directionOf(words);
    final style = DefaultTextStyle.of(context).style.copyWith(
          color: color ?? look.palette.text,
          fontWeight: look.typography.headingWeight,
          height: 1.18,
          letterSpacing: 0,
        );

    return LayoutBuilder(builder: (context, box) {
      var fits = size;
      final measure = TextPainter(
        textDirection: direction,
        maxLines: maxLines,
        textScaler: MediaQuery.textScalerOf(context),
      );
      while (fits > least) {
        measure
          ..text = TextSpan(text: words, style: style.copyWith(fontSize: fits))
          ..layout(maxWidth: box.maxWidth);
        if (!measure.didExceedMaxLines &&
            _breaksNoWord(measure, box.maxWidth)) {
          break;
        }
        fits -= _step;
      }
      measure.dispose();

      return Text(
        words,
        textDirection: direction,
        textAlign: textAlign ?? beginningOf(context),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        // Words of the other direction begin where the page begins, and not at its far side.
        textWidthBasis: TextWidthBasis.longestLine,
        style: style.copyWith(fontSize: fits < least ? least : fits),
      );
    });
  }

  static bool _breaksNoWord(TextPainter measure, double width) =>
      measure.minIntrinsicWidth <= width + .5;
}
