import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Words under each other on a picture, and a button beside them where there is room for both or
/// under them where there is not.
///
/// They take no more than [most]. What does not fit is left out, the least important first, rather
/// than made too small to be read; a screen reader reads all of it. The most important one is
/// always there.
class LavkooFittingWords extends MultiChildRenderObjectWidget {
  LavkooFittingWords({
    super.key,
    required this.most,
    this.gap = 12,
    required List<FittingLine> lines,
  }) : super(children: [for (final line in lines) _InItsPlace(line)]);

  final double most;

  /// The least space between the words and a button beside them.
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFittingWords(most, gap, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFittingWords)
          .takeOver(most, gap, Directionality.of(context));
}

/// One of the [LavkooFittingWords].
class FittingLine {
  const FittingLine({
    required this.importance,
    this.above = 0,
    this.isButton = false,
    required this.child,
  });

  /// What has the lowest is left out first.
  final int importance;

  /// The space above it, where something stands there.
  final double above;
  final bool isButton;
  final Widget child;
}

class _InItsPlace extends ParentDataWidget<_Line> {
  _InItsPlace(this.line) : super(child: line.child);

  final FittingLine line;

  @override
  void applyParentData(RenderObject renderObject) {
    final place = renderObject.parentData! as _Line;
    if (place.importance == line.importance &&
        place.above == line.above &&
        place.isButton == line.isButton) {
      return;
    }
    place
      ..importance = line.importance
      ..above = line.above
      ..isButton = line.isButton;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => LavkooFittingWords;
}

class _Line extends ContainerBoxParentData<RenderBox> {
  int importance = 0;
  double above = 0;
  bool isButton = false;
  bool isShown = true;
}

class _RenderFittingWords extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Line>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Line> {
  _RenderFittingWords(this._most, this._gap, this._direction);

  double _most;
  double _gap;
  TextDirection _direction;

  void takeOver(double most, double gap, TextDirection direction) {
    if (most == _most && gap == _gap && direction == _direction) return;
    _most = most;
    _gap = gap;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Line) child.parentData = _Line();
  }

  static _Line _lineOf(RenderBox child) => child.parentData! as _Line;

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final all = getChildrenAsList();
    for (final child in all) {
      child.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
      _lineOf(child).isShown = true;
    }

    final leaving = [...all]..sort((one, other) =>
        _lineOf(one).importance.compareTo(_lineOf(other).importance));
    var height = _place(all, width);
    for (final child in leaving.take(math.max(0, leaving.length - 1))) {
      if (height <= _most) break;
      _lineOf(child).isShown = false;
      height = _place(all, width);
    }
    size = constraints.constrain(Size(width, height));
  }

  /// Gives those that are shown their places, and says how much room they take.
  double _place(List<RenderBox> all, double width) {
    final shown = all.where((child) => _lineOf(child).isShown);
    final words = shown.where((child) => !_lineOf(child).isButton).toList();
    final button = shown.where((child) => _lineOf(child).isButton).firstOrNull;

    var foot = 0.0;
    var widest = 0.0;
    for (final (at, child) in words.indexed) {
      if (at > 0) foot += _lineOf(child).above;
      _put(child, foot, width);
      foot += child.size.height;
      widest = math.max(widest, child.size.width);
    }
    if (button == null) return foot;

    final isBeside = widest + _gap + button.size.width <= width;
    if (!isBeside) {
      if (words.isNotEmpty) foot += _lineOf(button).above;
      _put(button, foot, width);
      return foot + button.size.height;
    }
    final whole = math.max(foot, button.size.height);
    for (final child in words) {
      _lineOf(child).offset += Offset(0, (whole - foot) / 2);
    }
    _lineOf(button).offset = Offset(
        _direction == TextDirection.rtl ? 0 : width - button.size.width,
        (whole - button.size.height) / 2);
    return whole;
  }

  void _put(RenderBox child, double top, double width) =>
      _lineOf(child).offset = Offset(
          _direction == TextDirection.rtl ? width - child.size.width : 0, top);

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in getChildrenAsList()) {
      final line = _lineOf(child);
      if (line.isShown) context.paintChild(child, offset + line.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      getChildrenAsList().reversed.any((child) {
        final line = _lineOf(child);
        return line.isShown &&
            result.addWithPaintOffset(
              offset: line.offset,
              position: position,
              hitTest: (result, at) => child.hitTest(result, position: at),
            );
      });
}
