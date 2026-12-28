import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A price that no longer holds, with a line through the middle of each line it is written on.
///
/// The line is drawn here because the letters of the shop say where one goes and put it at their feet, where it reads as underlined.
class CrossedOutText extends StatelessWidget {
  const CrossedOutText(this.text,
      {super.key,
      this.style = const TextStyle(),
      this.maxLines,
      this.overflow});

  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => _CrossedOut(
        color: style.color ?? DefaultTextStyle.of(context).style.color!,
        child: Text(text,
            maxLines: maxLines,
            overflow: overflow,
            style: style,
            strutStyle:
                exactLines(DefaultTextStyle.of(context).style.merge(style))),
      );
}

class _CrossedOut extends SingleChildRenderObjectWidget {
  const _CrossedOut({required this.color, required super.child});

  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCrossedOut(color);

  @override
  void updateRenderObject(
          BuildContext context, covariant _RenderCrossedOut renderObject) =>
      renderObject.color = color;
}

class _RenderCrossedOut extends RenderProxyBox {
  _RenderCrossedOut(this._color);

  Color _color;
  set color(Color color) {
    if (color == _color) return;
    _color = color;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final letters = _lettersUnder(child);
    if (letters == null) return;

    final line = Paint()
      ..color = _color
      ..strokeWidth = 1.2;
    final at = offset + letters.localToGlobal(Offset.zero, ancestor: this);
    for (final box in letters.getBoxesForSelection(
        TextSelection(
            baseOffset: 0, extentOffset: letters.text.toPlainText().length),
        boxHeightStyle: BoxHeightStyle.max)) {
      final written = box.toRect().shift(at);
      context.canvas.drawLine(written.centerLeft, written.centerRight, line);
    }
  }

  static RenderParagraph? _lettersUnder(RenderObject? drawn) {
    if (drawn == null || drawn is RenderParagraph) {
      return drawn as RenderParagraph?;
    }
    RenderParagraph? found;
    drawn.visitChildren((child) => found ??= _lettersUnder(child));
    return found;
  }
}
