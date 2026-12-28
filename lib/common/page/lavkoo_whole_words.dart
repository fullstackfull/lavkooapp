import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Whether the reader asked for letters so large that what else stands beside each other goes under each other, and a name needs one line
/// more.
bool hasLargeLetters(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(_usual) > _usual * 1.15;

const double _usual = 14;

/// Steps its words down until the longest of them has room, so that none is broken in the middle, or, where they have one line alone, until
/// they stand on it.
class LavkooWholeWords extends SingleChildRenderObjectWidget {
  const LavkooWholeWords(Widget words, {super.key, this.least = _legible})
      : super(child: words);

  /// How small they become at the most. A word that would need to be smaller still is broken after all.
  final double least;

  static const double _legible = .7;

  /// How large words are drawn whose [longest] is so wide, where there is [width].
  static double shareOf(double longest, double width,
          {double least = _legible}) =>
      longest > width ? math.max(width / longest, least) : 1;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeWords(least);

  @override
  void updateRenderObject(
          BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderWholeWords).least = least;
}

class _RenderWholeWords extends RenderProxyBox {
  _RenderWholeWords(this._least);

  double _least;
  set least(double least) {
    if (least == _least) return;
    _least = least;
    markNeedsLayout();
  }

  double _shareIn(double width) => LavkooWholeWords.shareOf(
      child!.getMinIntrinsicWidth(double.infinity), width,
      least: _least);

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
