import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The outline of a surface of the garden.
///
/// Corners say what a thing is: 28 a stage or a sheet, 24 a pane, 16 a photograph, full round what
/// can be pressed, an arch what is counted or sold, a corner cut out what holds a round button.
@immutable
sealed class PaneOutline {
  const PaneOutline();

  Path pathOf(Rect box, TextDirection direction);

  /// The same outline as a rounded rectangle, where it [isRound]: those are cheaper to draw.
  RRect? roundOf(Rect box, TextDirection direction) => null;

  bool get isRound => false;
}

/// Ordinary round corners.
class RoundOutline extends PaneOutline {
  const RoundOutline(this.corners);

  RoundOutline.all(double radius) : this(BorderRadius.circular(radius));

  final BorderRadiusGeometry corners;

  @override
  bool get isRound => true;

  @override
  RRect roundOf(Rect box, TextDirection direction) =>
      corners.resolve(direction).toRRect(box);

  @override
  Path pathOf(Rect box, TextDirection direction) =>
      Path()..addRRect(roundOf(box, direction));

  @override
  bool operator ==(Object other) =>
      other is RoundOutline && other.corners == corners;

  @override
  int get hashCode => corners.hashCode;
}

/// What fills the whole screen: it goes on beyond the glass, so none of its edges is seen.
class ScreenOutline extends PaneOutline {
  const ScreenOutline();

  static const double _beyond = 4;

  @override
  Path pathOf(Rect box, TextDirection direction) =>
      Path()..addRect(box.inflate(_beyond));

  @override
  bool operator ==(Object other) => other is ScreenOutline;

  @override
  int get hashCode => (ScreenOutline).hashCode;
}

/// A sheet that comes up from the foot of the screen: it has an edge on every side but its own foot, where it goes on below the glass.
class SheetOutline extends PaneOutline {
  const SheetOutline(this.radius);

  final double radius;

  static const double _below = 80;

  @override
  Path pathOf(Rect box, TextDirection direction) => Path()
    ..addRRect(RRect.fromRectAndCorners(
        Rect.fromLTRB(box.left, box.top, box.right, box.bottom + _below),
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius)));

  @override
  bool operator ==(Object other) =>
      other is SheetOutline && other.radius == radius;

  @override
  int get hashCode => radius.hashCode;
}

/// The niche: an arch above, small corners below. The window of whatever is counted or sold.
class NicheOutline extends PaneOutline {
  const NicheOutline({this.foot = 16});

  final double foot;

  @override
  bool get isRound => true;

  @override
  RRect roundOf(Rect box, TextDirection direction) {
    final arch = Radius.circular(math.min(box.width / 2, box.height));
    final small = Radius.circular(math.min(foot, box.width / 2));
    return RRect.fromRectAndCorners(box,
        topLeft: arch, topRight: arch, bottomLeft: small, bottomRight: small);
  }

  @override
  Path pathOf(Rect box, TextDirection direction) =>
      Path()..addRRect(roundOf(box, direction));

  @override
  bool operator ==(Object other) => other is NicheOutline && other.foot == foot;

  @override
  int get hashCode => foot.hashCode;
}

/// Round corners of which one is really cut away, to hold a round button of [button] with [gap] of
/// the page's ground round it.
class NotchOutline extends PaneOutline {
  const NotchOutline({
    required this.radius,
    this.at = AlignmentDirectional.topEnd,
    this.button = 48,
    this.gap = 6,
    this.shoulder = 18,
  });

  final double radius;

  /// Which of the four corners.
  final AlignmentDirectional at;
  final double button;
  final double gap;

  /// How softly the edge turns into the cut.
  final double shoulder;

  double get cut => button + gap;

  @override
  Path pathOf(Rect box, TextDirection direction) {
    final corner = at.resolve(direction);
    final cutTopRight = _cutAtTheTopRight(box.size);
    final turned = Matrix4.identity()
      ..translateByDouble(box.center.dx, box.center.dy, 0, 1)
      ..scaleByDouble(corner.x < 0 ? -1 : 1, corner.y > 0 ? -1 : 1, 1, 1)
      ..translateByDouble(-box.width / 2, -box.height / 2, 0, 1);
    return cutTopRight.transform(turned.storage);
  }

  Path _cutAtTheTopRight(Size size) {
    final w = size.width, h = size.height;
    final r = math.min(radius, math.min(w, h) / 2);
    final c = math.min(cut, math.min(w, h) - r);
    final s = math.min(shoulder, c / 2);
    final hollow = Radius.circular(math.max(0, c - button / 2));

    return Path()
      ..moveTo(r, 0)
      ..lineTo(w - c - s, 0)
      ..arcToPoint(Offset(w - c, s), radius: Radius.circular(s))
      ..lineTo(w - c, math.max(s, c - hollow.x))
      ..arcToPoint(Offset(math.min(w - s, w - c + hollow.x), c),
          radius: hollow, clockwise: false)
      ..lineTo(w - s, c)
      ..arcToPoint(Offset(w, c + s), radius: Radius.circular(s))
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..close();
  }

  @override
  bool operator ==(Object other) =>
      other is NotchOutline &&
      other.radius == radius &&
      other.at == at &&
      other.button == button &&
      other.gap == gap &&
      other.shoulder == shoulder;

  @override
  int get hashCode => Object.hash(radius, at, button, gap, shoulder);
}

/// A ribbon that lies across a page: a swallow's tail is cut into both of its ends.
class RibbonOutline extends PaneOutline {
  const RibbonOutline({this.cut = 12});

  final double cut;

  @override
  Path pathOf(Rect box, TextDirection direction) => Path()
    ..addPolygon([
      box.topLeft,
      box.topRight,
      box.centerRight.translate(-cut, 0),
      box.bottomRight,
      box.bottomLeft,
      box.centerLeft.translate(cut, 0),
    ], true);

  @override
  bool operator ==(Object other) => other is RibbonOutline && other.cut == cut;

  @override
  int get hashCode => cut.hashCode;
}

/// A ticket: a bite out of both ends of the line it is torn along.
class TicketOutline extends PaneOutline {
  const TicketOutline(
      {this.radius = 18, this.bite = 9, this.tearAt, this.foot});

  final double radius;
  final double bite;

  /// How far from its start a ticket is torn from top to foot, as a part of its width; null is one
  /// that is torn from side to side.
  final double? tearAt;

  /// How high the part under a tear from side to side is; null is one in its middle.
  final double? foot;

  /// The two ends of the line it is torn along.
  (Offset, Offset) tearIn(Rect box, TextDirection direction) {
    if (tearAt case final share?) {
      final x = direction == TextDirection.ltr
          ? box.left + box.width * share
          : box.right - box.width * share;
      return (Offset(x, box.top), Offset(x, box.bottom));
    }
    final y = foot == null ? box.center.dy : box.bottom - foot!;
    return (Offset(box.left, y), Offset(box.right, y));
  }

  @override
  Path pathOf(Rect box, TextDirection direction) {
    final (one, other) = tearIn(box, direction);
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(box, Radius.circular(radius))),
      Path()
        ..addOval(Rect.fromCircle(center: one, radius: bite))
        ..addOval(Rect.fromCircle(center: other, radius: bite)),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TicketOutline &&
      other.radius == radius &&
      other.bite == bite &&
      other.tearAt == tearAt &&
      other.foot == foot;

  @override
  int get hashCode => Object.hash(radius, bite, tearAt, foot);
}

/// A receipt: paper whose foot was torn off the roll, bite beside bite.
class ReceiptOutline extends PaneOutline {
  const ReceiptOutline({this.radius = 20, this.bite = 5});

  final double radius;
  final double bite;

  /// Of the paper that is left between two bites.
  static const double _tooth = 3;

  @override
  Path pathOf(Rect box, TextDirection direction) {
    final corner = Radius.circular(math.min(radius, box.width / 2));
    final count = (box.width / (bite * 2 + _tooth)).floor();
    final step = box.width / count;
    final path = Path()
      ..moveTo(box.left, box.bottom)
      ..lineTo(box.left, box.top + corner.y)
      ..arcToPoint(Offset(box.left + corner.x, box.top), radius: corner)
      ..lineTo(box.right - corner.x, box.top)
      ..arcToPoint(Offset(box.right, box.top + corner.y), radius: corner)
      ..lineTo(box.right, box.bottom);
    for (var at = count - 1; at >= 0; at--) {
      final middle = box.left + step * (at + .5);
      path
        ..lineTo(middle + bite, box.bottom)
        ..arcToPoint(Offset(middle - bite, box.bottom),
            radius: Radius.circular(bite), clockwise: false);
    }
    return path..close();
  }

  @override
  bool operator ==(Object other) =>
      other is ReceiptOutline && other.radius == radius && other.bite == bite;

  @override
  int get hashCode => Object.hash(radius, bite);
}

/// The front of a pocket: round corners, and an upper edge that gives way in the middle, where the hand goes in.
class PocketOutline extends PaneOutline {
  const PocketOutline({this.depth = 20, this.corner = 28});

  /// How far the edge gives way.
  final double depth;
  final double corner;

  @override
  Path pathOf(Rect box, TextDirection direction) {
    final round = Radius.circular(corner);
    const shoulder = 18.0;

    return edgeOf(box)
      ..arcToPoint(Offset(box.right, box.top + shoulder),
          radius: const Radius.circular(shoulder))
      ..lineTo(box.right, box.bottom - corner)
      ..arcToPoint(Offset(box.right - corner, box.bottom), radius: round)
      ..lineTo(box.left + corner, box.bottom)
      ..arcToPoint(Offset(box.left, box.bottom - corner), radius: round)
      ..lineTo(box.left, box.top + shoulder)
      ..arcToPoint(Offset(box.left + shoulder, box.top),
          radius: const Radius.circular(shoulder))
      ..close();
  }

  /// The upper edge alone, for a seam that follows it.
  Path edgeOf(Rect box, {double inset = 0}) {
    const shoulder = 18.0;
    final from = Offset(box.left + shoulder, box.top + inset);
    final to = Offset(box.right - shoulder, box.top + inset);
    final middle = box.center.dx;
    final reach = box.width * .2;

    return Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(from.dx + reach, from.dy, middle - reach, from.dy + depth,
          middle, from.dy + depth)
      ..cubicTo(
          middle + reach, from.dy + depth, to.dx - reach, to.dy, to.dx, to.dy);
  }

  @override
  bool operator ==(Object other) =>
      other is PocketOutline && other.depth == depth && other.corner == corner;

  @override
  int get hashCode => Object.hash(depth, corner);
}

/// A swing tag: two corners are cut off on the side it is tied at, and between them is the hole for its cord.
class TagOutline extends PaneOutline {
  const TagOutline({
    this.tiedAt = AlignmentDirectional.centerStart,
    this.cut = 22,
    this.corner = 16,
    this.hole = 4.5,
    this.holeAt = 16,
  });

  /// The middle of one of its four sides.
  final AlignmentDirectional tiedAt;
  final double cut;
  final double corner;
  final double hole;

  /// How far the hole lies from the side it is tied at.
  final double holeAt;

  Offset holeIn(Rect box, TextDirection direction) {
    final side = tiedAt.resolve(direction);
    return side.withinRect(box).translate(-side.x * holeAt, -side.y * holeAt);
  }

  @override
  Path pathOf(Rect box, TextDirection direction) {
    final side = tiedAt.resolve(direction);
    final isUpright = side.y != 0;
    final long = isUpright ? box.height : box.width;
    final high = isUpright ? box.width : box.height;
    final c = math.min(cut, high / 2);
    final r = Radius.circular(math.min(corner, high / 2));
    // Drawn lying, tied at its left, and then turned to where it is tied.
    final lying = Path()
      ..moveTo(c, 0)
      ..lineTo(long - r.x, 0)
      ..arcToPoint(Offset(long, r.x), radius: r)
      ..lineTo(long, high - r.x)
      ..arcToPoint(Offset(long - r.x, high), radius: r)
      ..lineTo(c, high)
      ..lineTo(0, high - c)
      ..lineTo(0, c)
      ..close();
    final isFar = isUpright ? side.y > 0 : side.x > 0;
    final turned = Matrix4.identity()
      ..translateByDouble(box.left, box.top, 0, 1);
    if (isUpright) {
      turned.multiply(Matrix4(0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1));
    }
    if (isFar) {
      turned
        ..translateByDouble(long, 0, 0, 1)
        ..scaleByDouble(-1, 1, 1, 1);
    }

    return Path.combine(
      PathOperation.difference,
      lying.transform(turned.storage),
      Path()
        ..addOval(
            Rect.fromCircle(center: holeIn(box, direction), radius: hole)),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TagOutline &&
      other.tiedAt == tiedAt &&
      other.cut == cut &&
      other.corner == corner &&
      other.hole == hole &&
      other.holeAt == holeAt;

  @override
  int get hashCode => Object.hash(tiedAt, cut, corner, hole, holeAt);
}
