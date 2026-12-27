import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// Tells the first part of a page that it leads it: the page's header lies over the part until the
/// page is scrolled, so the part draws its picture up to the edge of the screen, [behind] higher
/// than its own place, and [before] on it.
class LavkooLead extends InheritedWidget {
  const LavkooLead({
    super.key,
    required this.behind,
    required this.covered,
    required this.look,
    this.before,
    required super.child,
  });

  /// How high the header is that lies over the part.
  final double behind;

  /// How far down the header and [before] lie on the picture, about. What a picture shows begins
  /// below it.
  final double covered;

  /// The look of the part's picture, which the header and [before] wear on it.
  final LavkooLook look;

  /// What the page shows between its header and the part, such as an announcement.
  final Widget? before;

  static LavkooLead? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LavkooLead>();

  @override
  bool updateShouldNotify(LavkooLead old) =>
      old.behind != behind ||
      old.covered != covered ||
      old.look != look ||
      old.before != before;
}

/// A picture that leads a page, and the words on it: the picture reaches from the edge of the screen,
/// behind the header, to the foot of the words.
class LavkooLeadingPicture extends StatelessWidget {
  const LavkooLeadingPicture({
    super.key,
    required this.lead,
    required this.picture,
    required this.child,
  });

  final LavkooLead lead;
  final Widget picture;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -lead.behind,
            left: 0,
            right: 0,
            bottom: 0,
            child: picture,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [if (lead.before case final before?) before, child],
          ),
        ],
      );
}

/// A photograph that comes out of the ground of the page and goes back into it, and words that stand
/// under it on the ground itself, where they are read over any photograph.
///
/// Both together are at least [height] high, and higher where the words need it.
class LavkooEmergingPicture extends StatelessWidget {
  const LavkooEmergingPicture({
    super.key,
    required this.height,
    required this.picture,
    required this.words,
    this.behind = 0,
  });

  final double height;
  final Widget picture;
  final Widget words;

  /// How far the picture goes up behind the header of the page.
  final double behind;

  /// How much of the picture is still seen under the first of the words.
  static const double _under = 34;

  /// How much of it stands free above the words, however much room they need.
  static const double _free = 64;

  /// Over how much of its foot the picture goes out.
  static const double _fades = 132;

  @override
  Widget build(BuildContext context) => _OverWords(
        height: height,
        behind: behind,
        free: _free,
        under: _under,
        children: [
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (place) => _light(place.size).createShader(place),
            child: picture,
          ),
          words,
        ],
      );

  LinearGradient _light(Size size) {
    final high = math.max(1.0, size.height);
    double at(double y) => (y / high).clamp(0.0, 1.0);
    // Under the header it is a guess of itself, so that the letters of the header stay readable.
    final stops = <(double, double)>[
      if (behind > 0) ...[(0, .16), (at(behind * .56), .42)],
      (at(behind), 1),
      (math.max(at(behind), at(high - _fades)), 1),
      (at(high - _fades * .42), .55),
      (at(high - _under * .8), .10),
      (1, 0),
    ];
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        for (final (_, light) in stops) Color.fromRGBO(255, 255, 255, light),
      ],
      stops: [for (final (stop, _) in stops) stop],
    );
  }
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
