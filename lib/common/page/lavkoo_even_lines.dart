import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A sentence in the middle of its place whose lines are about equally long, so that no word is left alone on the last one.
class LavkooEvenLines extends SingleChildRenderObjectWidget {
  const LavkooEvenLines(Text words, {super.key}) : super(child: words);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderEvenLines();
}

class _RenderEvenLines extends RenderShiftedBox {
  _RenderEvenLines() : super(null);

  /// As exactly as the width is looked for.
  static const double _step = 2;

  /// The narrowest room in which the words need no line more than in all of it. A line is not always as high as another, as letters of two
  /// languages are not: only one that is nearly a whole line higher is a line more.
  BoxConstraints _evenIn(BoxConstraints constraints) {
    final words = child!;
    final room = constraints.loosen();
    final line = words.getDryLayout(const BoxConstraints()).height;
    final highest = words.getDryLayout(room).height + line / 2;

    var enough =
        math.min(words.getMaxIntrinsicWidth(double.infinity), room.maxWidth);
    var tooNarrow =
        math.min(words.getMinIntrinsicWidth(double.infinity), enough);
    while (enough - tooNarrow > _step) {
      final between = (enough + tooNarrow) / 2;
      words.getDryLayout(room.copyWith(maxWidth: between)).height > highest
          ? tooNarrow = between
          : enough = between;
    }
    return room.copyWith(maxWidth: enough);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_evenIn(constraints)));

  @override
  double? computeDryBaseline(
          BoxConstraints constraints, TextBaseline baseline) =>
      child!.getDryBaseline(_evenIn(constraints), baseline);

  @override
  void performLayout() {
    final words = child!..layout(_evenIn(constraints), parentUsesSize: true);
    size = constraints.constrain(words.size);
    (words.parentData! as BoxParentData).offset =
        Offset((size.width - words.size.width) / 2, 0);
  }
}
