import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

/// A photograph that comes out of the ground it lies on and goes back into it, and words that stand
/// under it on the ground itself, where they are read under any photograph. What the photograph is
/// of is seen above them.
///
/// Both together are at least [height] high, and higher where the words need it.
class LavkooEmergingPicture extends StatelessWidget {
  const LavkooEmergingPicture({
    super.key,
    this.height = 0,
    required this.picture,
    required this.words,
    this.ground,
    this.behind = 0,
    this.free = 64,
    this.under = 34,
    this.fades = 132,
    this.underTheHeader = (.16, .42),
  });

  /// What a photograph goes out into where nothing else is asked for, by day as by night.
  static const Color night = Color(0xFF04231A);

  /// Over how much of its foot a photograph on a tile goes out.
  static const double onATile = 84;

  final double height;
  final Widget picture;
  final Widget words;

  /// The colour the photograph goes out into. Null is whatever lies behind it, which costs a layer
  /// more.
  final Color? ground;

  /// How far the photograph goes up behind the header of the page.
  final double behind;

  /// How much of it stands above the words, however much room they need.
  final double free;

  /// How much of it lies under the first of the words.
  final double under;

  /// Over how much of its foot it goes out.
  final double fades;

  /// How much of it is seen at the edge of the glass and in the middle of the header: a guess of itself, so that the letters of the header
  /// stay readable. More where only buttons with a ground of their own lie there.
  final (double, double) underTheHeader;

  @override
  Widget build(BuildContext context) => switch (ground) {
        null => _laidOut(ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (place) => _light(place.size).createShader(place),
            child: picture,
          )),
        final ground => ColoredBox(
            color: ground,
            child: _laidOut(CustomPaint(
              foregroundPainter: _GoingOut(ground: ground, fades: fades),
              child: picture,
            )),
          ),
      };

  Widget _laidOut(Widget picture) => _OverWords(
        height: height,
        behind: behind,
        free: free,
        under: under,
        children: [picture, words],
      );

  /// How much of the photograph is seen from its head to its foot.
  LinearGradient _light(Size size) {
    double at(double y) => _shareOf(y, size.height);
    final full = math.max(at(behind), at(size.height - fades));

    return _downwards([
      if (behind > 0) ...[
        (0, Colors.white.withValues(alpha: underTheHeader.$1)),
        (at(behind * .56), Colors.white.withValues(alpha: underTheHeader.$2)),
      ],
      (at(behind), Colors.white),
      (full, Colors.white),
      (
        math.max(full, at(size.height - fades * .42)),
        Colors.white.withValues(alpha: .55)
      ),
      (
        math.max(full, at(size.height - fades * .2)),
        Colors.white.withValues(alpha: .1)
      ),
      (1, Colors.white.withValues(alpha: 0)),
    ]);
  }
}

double _shareOf(double y, double height) =>
    (y / math.max(1, height)).clamp(0.0, 1.0);

LinearGradient _downwards(List<(double, Color)> stops) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [for (final (_, color) in stops) color],
      stops: [for (final (stop, _) in stops) stop],
    );

/// The ground that comes over the foot of a photograph.
class _GoingOut extends CustomPainter {
  const _GoingOut({required this.ground, required this.fades});

  final Color ground;
  final double fades;

  @override
  void paint(Canvas canvas, Size size) {
    double at(double fromTheFoot) =>
        _shareOf(size.height - fromTheFoot, size.height);
    // One pixel further than the photograph: where both end inside of a pixel, a line of it would be
    // seen beside the ground.
    final place = Rect.fromLTRB(-1, 0, size.width + 1, size.height + 1);
    void pour(List<(double, Color)> stops, BlendMode mode) => canvas.drawRect(
        place,
        Paint()
          ..blendMode = mode
          ..shader = _downwards(stops).createShader(Offset.zero & size));

    // Its own light falls first. A pale photograph would go out in grey under the ground alone.
    if (isDarkColor(ground)) {
      pour([
        (at(fades * 1.1), Colors.white),
        (at(fades * .55), Color.lerp(Colors.white, ground, .3)!),
        (1, ground),
      ], BlendMode.multiply);
    }
    pour([
      (at(fades * .92), ground.withValues(alpha: 0)),
      (at(fades * .68), ground.withValues(alpha: .1)),
      (at(fades * .44), ground.withValues(alpha: .38)),
      (at(fades * .24), ground.withValues(alpha: .74)),
      (at(fades * .1), ground.withValues(alpha: .95)),
      (1, ground),
    ], BlendMode.srcOver);
  }

  @override
  bool shouldRepaint(_GoingOut old) =>
      old.ground != ground || old.fades != fades;
}

/// Lays its first child over all the room its second leaves, and some of its own.
class _OverWords extends MultiChildRenderObjectWidget {
  const _OverWords({
    required this.height,
    required this.behind,
    required this.free,
    required this.under,
    required super.children,
  });

  final double height;
  final double behind;
  final double free;
  final double under;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverWords(height, behind, free, under);

  @override
  void updateRenderObject(
          BuildContext context, _RenderOverWords renderObject) =>
      renderObject
        ..height = height
        ..behind = behind
        ..free = free
        ..under = under;
}

class _Place extends ContainerBoxParentData<RenderBox> {}

class _RenderOverWords extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderOverWords(this._height, this._behind, this._free, this._under);

  double _height;
  set height(double height) {
    if (height == _height) return;
    _height = height;
    markNeedsLayout();
  }

  double _behind;
  set behind(double behind) {
    if (behind == _behind) return;
    _behind = behind;
    markNeedsLayout();
  }

  double _free;
  set free(double free) {
    if (free == _free) return;
    _free = free;
    markNeedsLayout();
  }

  double _under;
  set under(double under) {
    if (under == _under) return;
    _under = under;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  @override
  void performLayout() {
    final picture = firstChild!;
    final words = lastChild!;
    final width = constraints.maxWidth;

    words.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    size = constraints
        .constrain(Size(width, math.max(_height, words.size.height + _free)));
    final top = size.height - words.size.height;
    picture.layout(
        BoxConstraints.tight(Size(width, math.max(0, _behind + top + _under))));
    (picture.parentData! as _Place).offset = Offset(0, -_behind);
    (words.parentData! as _Place).offset = Offset(0, top);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
