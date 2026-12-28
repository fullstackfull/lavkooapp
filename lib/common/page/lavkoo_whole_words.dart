import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Steps its words down until the longest of them has room, so that none is broken in the middle.
class LavkooWholeWords extends SingleChildRenderObjectWidget {
  const LavkooWholeWords(Text words, {super.key}) : super(child: words);

  /// Nobody reads what is smaller still, and a longer word is broken after all.
  static const double _least = .7;

  /// How large words are drawn whose [longest] is so wide, where there is [width].
  static double shareOf(double longest, double width) =>
      longest > width ? math.max(width / longest, _least) : 1;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  double _shareIn(double width) => LavkooWholeWords.shareOf(
      child!.getMinIntrinsicWidth(double.infinity), width);

  double _heightIn(double width, double Function(double width) heightOf) {
    final share = _shareIn(width);
    return heightOf(width / share) * share;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightIn(width, child!.getMinIntrinsicHeight);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightIn(width, child!.getMaxIntrinsicHeight);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final share = _shareIn(constraints.maxWidth);
    return constraints
        .constrain(child!.getDryLayout(constraints / share) * share);
  }

  @override
  double? computeDryBaseline(
      BoxConstraints constraints, TextBaseline baseline) {
    final share = _shareIn(constraints.maxWidth);
    final line = child!.getDryBaseline(constraints / share, baseline);
    return line == null ? null : line * share;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = child!.getDistanceToActualBaseline(baseline);
    return line == null ? null : line * _share;
  }

  double _share = 1;

  @override
  void performLayout() {
    _share = _shareIn(constraints.maxWidth);
    child!.layout(constraints / _share, parentUsesSize: true);
    size = constraints.constrain(child!.size * _share);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.scaleByDouble(_share, _share, 1, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_share == 1) return super.paint(context, offset);
    layer = context.pushTransform(needsCompositing, offset,
        Matrix4.diagonal3Values(_share, _share, 1), super.paint,
        oldLayer: layer as TransformLayer?);
  }
}
