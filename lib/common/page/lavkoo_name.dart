import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A [name] without who makes the thing, for a place that tells the [maker] on a line of its own:
/// what it is has that much more room, and is not cut.
String withoutMaker(String name, String maker) {
  if (maker.isEmpty) return name;

  final who = RegExp.escape(maker);
  final rest = name
      .replaceFirst(RegExp('^$who\\s+', caseSensitive: false), '')
      .replaceFirst(RegExp('\\s+من\\s+$who(?=\\s|\$)'), '');
  if (rest == name || !_word.hasMatch(rest)) return name;
  return rest[0].toUpperCase() + rest.substring(1);
}

final RegExp _word = RegExp(r'\p{L}{2,}', unicode: true);

/// The name of something that is sold, or of a way into the shop. It is read in its own direction
/// and begins where the page's words begin, and its lines are about of one length: the number at
/// the end of a name is never left alone on a line of its own.
class LavkooName extends StatelessWidget {
  const LavkooName(
    this.name, {
    super.key,
    required this.style,
    this.maxLines = 2,
    this.isCentred = false,
    this.found = '',
    this.foundStyle,
  });

  final String name;
  final TextStyle style;
  final int maxLines;
  final bool isCentred;

  /// What was looked for: wherever it is in the name it stands out in [foundStyle].
  final String found;
  final TextStyle? foundStyle;

  List<TextSpan> get _parts {
    if (found.isEmpty) return [TextSpan(text: name)];

    return [
      for (final (part, isFound) in _split(name, found))
        TextSpan(text: part, style: isFound ? foundStyle : null),
    ];
  }

  static Iterable<(String, bool)> _split(String name, String found) sync* {
    var end = 0;
    for (final match
        in RegExp(RegExp.escape(found), caseSensitive: false, unicode: true)
            .allMatches(name)) {
      if (match.start > end) yield (name.substring(end, match.start), false);
      yield (match[0]!, true);
      end = match.end;
    }
    if (end < name.length) yield (name.substring(end), false);
  }

  @override
  Widget build(BuildContext context) {
    final direction = directionOf(name);
    final written = DefaultTextStyle.of(context).style.merge(style);

    final words = TextSpan(style: written, children: _parts);

    final side = isCentred ? TextAlign.center : beginningOf(context);

    return _EvenLines(
      measure: words,
      side: side,
      direction: direction,
      scaler: MediaQuery.textScalerOf(context),
      maxLines: maxLines,
      child: Text.rich(
        words,
        strutStyle: exactLines(written),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textDirection: direction,
        textAlign: side,
      ),
    );
  }
}

/// Gives a text as much less room as it can be given without another line, and sets it to its side of the room it does not take.
class _EvenLines extends SingleChildRenderObjectWidget {
  const _EvenLines({
    required this.measure,
    required this.side,
    required this.direction,
    required this.scaler,
    required this.maxLines,
    required super.child,
  });

  final TextSpan measure;
  final TextAlign side;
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

class _RenderEvenLines extends RenderShiftedBox {
  _RenderEvenLines(this._words) : super(null);

  _EvenLines _words;
  set words(_EvenLines words) {
    final isTheSame = words.measure == _words.measure &&
        words.side == _words.side &&
        words.direction == _words.direction &&
        words.scaler == _words.scaler &&
        words.maxLines == _words.maxLines;
    _words = words;
    if (!isTheSame) markNeedsLayout();
  }

  /// How exactly the narrowest room is looked for.
  static const double _step = 4;

  /// Letters are read down to this size: a name that needs one line more than it has steps down to it before it is cut.
  static const double _smallest = 13;
  static const double _smaller = .04;
  static const double _hair = .01;

  /// How large the letters are drawn.
  double _share = 1;

  /// The room of the words, and how large they are drawn in it.
  (BoxConstraints, double) _narrowed(BoxConstraints room) {
    if (!room.hasBoundedWidth || _words.maxLines < 2) return (room, 1);
    final text = TextPainter(
      text: _words.measure,
      textDirection: _words.direction,
      textScaler: _words.scaler,
    );
    // Not their height: two lines of the same words may differ in it with where they break.
    int linesIn(double width) =>
        (text..layout(maxWidth: width)).computeLineMetrics().length;
    final smallest = _smallest / (_words.measure.style?.fontSize ?? _smallest);
    var share = 1.0;
    var lines = linesIn(room.maxWidth);
    while (lines > _words.maxLines && share > smallest) {
      share = math.max(share - _smaller, smallest);
      lines = linesIn(room.maxWidth / share);
    }
    if (lines < 2 || lines > _words.maxLines) {
      text.dispose();
      return (room / share, share);
    }

    var enough = room.maxWidth / share;
    var least = math.min(text.minIntrinsicWidth, enough);
    while (enough - least > _step) {
      final middle = (least + enough) / 2;
      if (linesIn(middle) > lines) {
        least = middle;
      } else {
        enough = middle;
      }
    }
    text.dispose();

    final drawn = room / share;
    return (
      BoxConstraints(
        minWidth: math.min(drawn.minWidth, enough),
        maxWidth: enough,
        minHeight: drawn.minHeight,
        maxHeight: drawn.maxHeight,
      ),
      share,
    );
  }

  @override
  void performLayout() {
    final (room, share) = _narrowed(constraints);
    _share = share;
    child!.layout(room, parentUsesSize: true);
    final drawn = Size(
        child!.size.width * share > constraints.maxWidth - _hair
            ? constraints.maxWidth
            : child!.size.width * share,
        child!.size.height * share);
    size = constraints.constrain(drawn);

    final free = size.width - drawn.width;
    (child!.parentData! as BoxParentData).offset = Offset(
        switch (_words.side) {
          TextAlign.right => free,
          TextAlign.center => free / 2,
          _ => 0,
        },
        0);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final (room, share) = _narrowed(constraints);
    return constraints.constrain(child!.getDryLayout(room) * share);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      switch (child!.getDistanceToActualBaseline(baseline)) {
        final line? => line * _share,
        null => null,
      };

  Offset get _place => (child!.parentData! as BoxParentData).offset;

  Matrix4 get _drawnSmaller => Matrix4.diagonal3Values(_share, _share, 1);

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) => transform
    ..translateByDouble(_place.dx, _place.dy, 0, 1)
    ..multiply(_drawnSmaller);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_share == 1) {
      layer = null;
      return super.paint(context, offset);
    }
    layer = context.pushTransform(needsCompositing, offset + _place,
        _drawnSmaller, (context, offset) => context.paintChild(child!, offset),
        oldLayer: layer is TransformLayer ? layer as TransformLayer? : null);
  }
}
