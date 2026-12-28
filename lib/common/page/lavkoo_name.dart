import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The name of something that is sold, or of a way into the shop. It is read in its own direction
/// and begins where the page's words begin, and its lines are about of one length: the number at
/// the end of a name is never left alone on a line of its own.
class LavkooName extends StatelessWidget {
  const LavkooName(
    this.name, {
    super.key,
    required this.style,
    this.maxLines = 2,
  });

  final String name;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final direction = directionOf(name);
    final isPageRtl = Directionality.of(context) == TextDirection.rtl;

    return _EvenLines(
      measure: TextSpan(
          text: name, style: DefaultTextStyle.of(context).style.merge(style)),
      direction: direction,
      scaler: MediaQuery.textScalerOf(context),
      maxLines: maxLines,
      child: Text(
        name,
        style: style,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textDirection: direction,
        textAlign: isPageRtl ? TextAlign.right : TextAlign.left,
      ),
    );
  }
}

/// Gives a text as much less room as it can be given without another line.
class _EvenLines extends SingleChildRenderObjectWidget {
  const _EvenLines({
    required this.measure,
    required this.direction,
    required this.scaler,
    required this.maxLines,
    required super.child,
  });

  final TextSpan measure;
  final TextDirection direction;
  final TextScaler scaler;
  final int maxLines;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenLines(this);

  @override
  void updateRenderObject(
          BuildContext context, _RenderEvenLines renderObject) =>
      renderObject.words = this;
}

class _RenderEvenLines extends RenderProxyBox {
  _RenderEvenLines(this._words);

  _EvenLines _words;
  set words(_EvenLines words) {
    final isTheSame = words.measure == _words.measure &&
        words.direction == _words.direction &&
        words.scaler == _words.scaler &&
        words.maxLines == _words.maxLines;
    _words = words;
    if (!isTheSame) markNeedsLayout();
  }

  /// How exactly the narrowest room is looked for.
  static const double _step = 4;

  BoxConstraints _narrowed(BoxConstraints room) {
    if (!room.hasBoundedWidth || room.hasTightWidth || _words.maxLines < 2) {
      return room;
    }
    final text = TextPainter(
      text: _words.measure,
      textDirection: _words.direction,
      textScaler: _words.scaler,
    )..layout(maxWidth: room.maxWidth);
    final lines = text.computeLineMetrics().length;
    if (lines < 2 || lines > _words.maxLines) {
      text.dispose();
      return room;
    }

    final height = text.height;
    var least = math.min(text.minIntrinsicWidth, room.maxWidth);
    var enough = room.maxWidth;
    while (enough - least > _step) {
      final middle = (least + enough) / 2;
      text.layout(maxWidth: middle);
      if (text.height > height) {
        least = middle;
      } else {
        enough = middle;
      }
    }
    text.dispose();

    return BoxConstraints(
      minWidth: math.min(room.minWidth, enough),
      maxWidth: enough,
      minHeight: room.minHeight,
      maxHeight: room.maxHeight,
    );
  }

  @override
  void performLayout() {
    child!.layout(_narrowed(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_narrowed(constraints)));
}
