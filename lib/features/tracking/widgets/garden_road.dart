import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/garden_glow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A lamp of the [GardenRoad], or its door, and what is written over it.
class RoadStation {
  const RoadStation(
      {required this.place,
      required this.name,
      this.when,
      this.isBehind = false});

  /// Which of the five places of the garden it stands at; the last is the door.
  final int place;
  final String name;

  /// The day and the hour the order was there, or is expected.
  final String? when;
  final bool isBehind;
}

/// The way of an order through the garden at night, in perspective: it leaves the shop far away and comes nearer until it stands at the
/// customer's door. A lamp burns at every station it has passed. An order that was stopped leaves the road at the lamp it had come to.
class GardenRoad extends StatelessWidget {
  const GardenRoad({super.key, required this.stations, this.exit});

  /// Nothing is known of the order yet: the garden lies in the dark, and what is told afterwards lights it.
  const GardenRoad.dark({super.key})
      : stations = const [],
        exit = null;

  static const double aspectRatio = _RoadShape.width / _RoadShape.height;

  final List<RoadStation> stations;

  /// What stopped the order, named and dated as a station is.
  final RoadStation? exit;

  /// The last station that is behind the order.
  RoadStation? get _now =>
      stations.where((station) => station.isBehind).lastOrNull;

  /// How much of the road is lit, counted in places from the shop.
  double get _walked {
    final now = _now;
    if (now == null) return 0;
    final hasStopped = exit != null || now.place == _RoadShape.door;
    return now.place + 1 + (hasStopped ? 0 : _RoadShape.beyondTheLamp);
  }

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final now = _now;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(builder: (context, box) {
        final scale = box.maxWidth / _RoadShape.width;

        return Stack(children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                      begin: motion.distance > 0 ? 0 : null, end: _walked),
                  duration: motion.duration * 3,
                  curve: motion.curve,
                  builder: (context, lit, _) => CustomPaint(
                    painter: _GardenPainter(
                      lit: lit,
                      places: stations.isEmpty
                          ? const [0, 1, 2, 3, _RoadShape.door]
                          : [for (final one in stations) one.place],
                      endsAfter: exit == null ? null : now?.place ?? 0,
                      garden: LavkooLook.of(context).night.garden,
                      isRtl: isRtl,
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final station in stations)
            // Where an order was stopped, the lamps it never comes to need no name.
            if (exit == null || station.isBehind)
              _label(context, station, scale, isRtl,
                  isNow: exit == null && station == now),
          if (exit case final exit?) _exit(context, exit, scale, isRtl),
        ]);
      }),
    );
  }

  Widget _label(
      BuildContext context, RoadStation station, double scale, bool isRtl,
      {required bool isNow}) {
    final isRight = _RoadShape.standsRight(station.place, isRtl);

    return Positioned(
      bottom: (_RoadShape.height - _RoadShape.topOf(station.place) + 5) * scale,
      left: isRight ? null : 16,
      right: isRight ? 16 : null,
      width: _RoadShape.roomFor(station.place) * scale,
      child: _Words(station, isRight: isRight, isNow: isNow),
    );
  }

  Widget _exit(
      BuildContext context, RoadStation exit, double scale, bool isRtl) {
    final end = _RoadShape.exitOf(_now?.place ?? 0);
    final isRight = (end.dx > _RoadShape.width / 2) == isRtl;

    return Positioned(
      top: (end.dy + 20) * scale,
      left: isRight ? null : 16,
      right: isRight ? 16 : null,
      width: 170 * scale,
      child: _Words(exit, isRight: isRight, isNow: false, hasFailed: true),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.station,
      {required this.isRight, required this.isNow, this.hasFailed = false});

  final RoadStation station;
  final bool isRight;
  final bool isNow;
  final bool hasFailed;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final beginsHere =
        isRight == (Directionality.of(context) == TextDirection.rtl);

    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          beginsHere ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(station.name,
            textAlign: beginsHere ? TextAlign.start : TextAlign.end,
            style: isNow || hasFailed
                ? tajawalBlack.copyWith(
                    fontSize: 17,
                    height: 1.3,
                    color:
                        hasFailed ? night.garden.back : night.garden.sandBright)
                : textBold.copyWith(
                    fontSize: 14,
                    height: 1.35,
                    color: station.isBehind
                        ? night.palette.text
                        : night.palette.mutedText)),
        if (station.when case final hour?)
          Text(hour,
              textAlign: beginsHere ? TextAlign.start : TextAlign.end,
              style: textRegular.copyWith(
                  fontSize: 13, height: 1.45, color: night.garden.secondInk)),
      ],
    );

    // The garden does not grow with the letters, so they grow in it only as far as they leave the road free.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: station.place == 0
          ? FittedBox(
              fit: BoxFit.scaleDown,
              alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
              child: words)
          : words,
    );
  }
}

/// Where everything stands in a garden [width] wide, as it is for one who reads from the right; for the others it is turned round.
abstract final class _RoadShape {
  static const double width = 392;
  static const double height = 508;

  /// How far the order has gone on past the lamp it was last seen at.
  static const double beyondTheLamp = .42;

  static const Offset shop = Offset(196, 66);
  static const Offset near = Offset(176, 536);
  static const List<Offset> places = [
    Offset(256, 106),
    Offset(152, 154),
    Offset(250, 222),
    Offset(166, 312),
    Offset(212, 432),
  ];

  static const int door = 4;
  static const int _samples = 24;

  static double breadth(double y) =>
      5 + math.pow(math.max(0, (y - 62) / 466), 1.5) * 92;

  static double nearness(double y) => .42 + (y - 62) / 466 * 1.05;

  static bool _isOnTheRight(int place) => place.isEven;

  static bool standsRight(int place, bool isRtl) =>
      _isOnTheRight(place) == isRtl;

  /// Where the lamp of [place], or the door, touches the ground.
  static Offset footOf(int place) {
    final at = places[place];
    final away = place == door
        ? breadth(at.dy) + 34
        : breadth(at.dy) + 12 * nearness(at.dy);
    return Offset(at.dx + (_isOnTheRight(place) ? away : -away),
        place == door ? at.dy + 6 : at.dy);
  }

  /// The highest point of what stands at [place].
  static double topOf(int place) => place == door
      ? footOf(place).dy - 78
      : footOf(place).dy - 55 * nearness(places[place].dy);

  static double roomFor(int place) =>
      const <double>[156, 156, 170, 150, 146][place];

  /// Where an order that was stopped after [place] lies. What is told of it stands under it, so the last two lie high enough for that.
  static Offset exitOf(int place) => const [
        Offset(324, 160),
        Offset(66, 228),
        Offset(326, 284),
        Offset(62, 392),
        Offset(62, 400),
      ][place];

  /// The lamp in whose place the words about the end stand, if the order was stopped after [place].
  static int besideTheExitOf(int place) => place + 2;

  /// The middle of the road from the shop to the reader, each point with how many stations it has passed.
  static final List<(Offset, double)> middle = () {
    final all = [shop, ...places, near];
    return [
      for (var part = 1; part < all.length; part++)
        for (var at = part > 1 ? 1 : 0; at <= _samples; at++)
          (
            _between(all[part - 1], all[part], at / _samples),
            part - 1 + at / _samples
          ),
    ];
  }();

  static Offset _between(Offset a, Offset b, double t) {
    final turn = (a.dy + b.dy) / 2, u = 1 - t;
    double along(double p, double q, double r, double s) =>
        u * u * u * p + 3 * u * u * t * q + 3 * u * t * t * r + t * t * t * s;
    return Offset(along(a.dx, a.dx, b.dx, b.dx), along(a.dy, turn, turn, b.dy));
  }

  static Path strip(List<(Offset, double)> points, double share) {
    final left = <Offset>[], right = <Offset>[];
    for (var at = 0; at < points.length; at++) {
      final from = points[math.max(0, at - 1)].$1;
      final to = points[math.min(points.length - 1, at + 1)].$1;
      final way = to - from;
      final length = way.distance == 0 ? 1.0 : way.distance;
      final half = breadth(points[at].$1.dy) * share;
      // The road lies on the ground, so its edges are nearer each other from top to bottom than from side to side.
      final edge = Offset(-way.dy / length * half, way.dx / length * half * .5);
      left.add(points[at].$1 + edge);
      right.add(points[at].$1 - edge);
    }
    return Path()..addPolygon([...left, ...right.reversed], true);
  }
}

class _GardenPainter extends CustomPainter {
  const _GardenPainter(
      {required this.lit,
      required this.places,
      required this.endsAfter,
      required this.garden,
      required this.isRtl});

  /// How much of the road shines, counted in places from the shop.
  final double lit;
  final List<int> places;

  /// The place where the order left the road, if it did.
  final int? endsAfter;
  final GardenColors garden;
  final bool isRtl;

  /// What lies in the shade of the garden.
  Color get _dark => Color.lerp(garden.lampInk, Colors.black, .55)!;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.width / _RoadShape.width);
    if (!isRtl) {
      canvas
        ..translate(_RoadShape.width, 0)
        ..scale(-1, 1);
    }

    _moon(canvas);
    _hills(canvas);
    _road(canvas);
    _shop(canvas);
    if (places.contains(_RoadShape.door)) {
      _door(canvas, _lightOf(_RoadShape.door));
    }
    final last = endsAfter;
    for (final place in places) {
      if (place == _RoadShape.door) continue;
      if (last != null && place == _RoadShape.besideTheExitOf(last)) continue;
      _lamp(canvas, place, _lightOf(place));
    }
    if (last != null) {
      _wayOut(canvas, last);
    } else if (lit > 0 && lit < _RoadShape.door + 1) {
      _walker(canvas, _pointAt(lit));
    }
    canvas.restore();
  }

  double _lightOf(int place) => ((lit - place - .7) / .3).clamp(0.0, 1.0);

  Offset _pointAt(double way) => _RoadShape.middle
      .lastWhere((point) => point.$2 <= way,
          orElse: () => _RoadShape.middle.first)
      .$1;

  void _glow(Canvas canvas, Offset at, double radius, double strength,
          {Color? colour}) =>
      paintGardenGlow(
          canvas, at, radius, strength, colour ?? garden.sandBright);

  void _moon(Canvas canvas) {
    const at = Offset(92, 50);
    _glow(canvas, at, 74, .7);
    canvas.drawPath(
        Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: at, radius: 15)),
            Path()
              ..addOval(Rect.fromCircle(
                  center: at.translate(-6.5, -4), radius: 12.5))),
        Paint()..color = garden.sandBright);
  }

  void _hills(Canvas canvas) {
    void hill(double alpha, Path shape) => canvas.drawPath(
        shape
          ..lineTo(_RoadShape.width, _RoadShape.height)
          ..lineTo(0, _RoadShape.height)
          ..close(),
        Paint()..color = _dark.withValues(alpha: alpha));

    hill(
        .22,
        Path()
          ..moveTo(0, 94)
          ..cubicTo(70, 60, 128, 58, 196, 78)
          ..cubicTo(264, 98, 328, 90, 392, 64));
    hill(
        .22,
        Path()
          ..moveTo(0, 176)
          ..cubicTo(88, 146, 150, 172, 214, 180)
          ..cubicTo(278, 188, 334, 162, 392, 158));
    hill(
        .26,
        Path()
          ..moveTo(0, 286)
          ..cubicTo(70, 264, 160, 290, 230, 288)
          ..cubicTo(300, 286, 340, 268, 392, 264));
  }

  void _road(Canvas canvas) {
    canvas.drawPath(
        _RoadShape.strip(_RoadShape.middle, 1),
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                garden.rest.withValues(alpha: .2),
                garden.rest.withValues(alpha: .46),
              ]).createShader(
              const Rect.fromLTWH(0, 66, _RoadShape.width, _RoadShape.height)));

    final behind = [
      for (final point in _RoadShape.middle)
        if (point.$2 <= lit) point,
    ];
    if (behind.length < 2) return;
    canvas.drawPath(
        _RoadShape.strip(behind, .2), Paint()..color = garden.sandBright);
  }

  void _shop(Canvas canvas) {
    const at = _RoadShape.shop;
    final wall = RRect.fromRectAndCorners(
        Rect.fromLTRB(at.dx - 20, at.dy - 33, at.dx + 20, at.dy),
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18));
    final light = Paint()..color = garden.sandBright;
    canvas
      ..drawRRect(wall, Paint()..color = _dark)
      ..drawRRect(
          wall,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = garden.sand)
      ..drawRRect(
          RRect.fromRectAndCorners(
              Rect.fromLTRB(at.dx - 6, at.dy - 15, at.dx + 6, at.dy),
              topLeft: const Radius.circular(6),
              topRight: const Radius.circular(6)),
          light)
      ..drawRect(Rect.fromLTWH(at.dx - 15, at.dy - 14, 5, 6), light)
      ..drawRect(Rect.fromLTWH(at.dx + 10, at.dy - 14, 5, 6), light);
  }

  void _lamp(Canvas canvas, int place, double light) {
    final scale = _RoadShape.nearness(_RoadShape.places[place].dy);
    final foot = _RoadShape.footOf(place);
    final metal = Paint()
      ..color = Color.lerp(garden.rest, garden.sand, light)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * scale
      ..strokeCap = StrokeCap.round;
    _glow(canvas, foot.translate(0, -41 * scale), 42 * scale, light);
    if (light > 0) {
      canvas.drawOval(
          Rect.fromCenter(center: foot, width: 46 * scale, height: 9 * scale),
          Paint()..color = garden.sandBright.withValues(alpha: .16 * light));
    }

    final glass = RRect.fromRectAndCorners(
        Rect.fromLTRB(foot.dx - 7 * scale, foot.dy - 50 * scale,
            foot.dx + 7 * scale, foot.dy - 32 * scale),
        topLeft: Radius.circular(7 * scale),
        topRight: Radius.circular(7 * scale));
    canvas
      ..drawLine(foot, foot.translate(0, -31 * scale), metal)
      ..drawLine(foot.translate(-10 * scale, -32 * scale),
          foot.translate(10 * scale, -32 * scale), metal)
      ..drawLine(
          foot.translate(-6 * scale, 0), foot.translate(6 * scale, 0), metal)
      ..drawRRect(
          glass,
          Paint()
            ..color = Color.lerp(
                garden.rest.withValues(alpha: .18), garden.sandBright, light)!)
      ..drawRRect(glass, metal..strokeWidth = 1.6 * scale);
  }

  /// The door: dark until the order stands before it, then the light of the house falls on the road.
  void _door(Canvas canvas, double light) {
    final foot = _RoadShape.footOf(_RoadShape.door);
    RRect arch(double half, double high) => RRect.fromRectAndCorners(
        Rect.fromLTRB(foot.dx - half, foot.dy - high, foot.dx + half, foot.dy),
        topLeft: Radius.circular(half),
        topRight: Radius.circular(half));

    _glow(canvas, foot.translate(0, -36), 96, light);
    if (light > 0) {
      canvas.drawPath(
          Path()
            ..moveTo(foot.dx - 15, foot.dy)
            ..lineTo(foot.dx + 15, foot.dy)
            ..lineTo(foot.dx - 6, foot.dy + 64)
            ..lineTo(foot.dx - 96, foot.dy + 64)
            ..close(),
          Paint()
            ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  garden.sandBright.withValues(alpha: .5 * light),
                  garden.sandBright.withValues(alpha: 0),
                ]).createShader(Rect.fromLTWH(foot.dx - 96, foot.dy, 120, 64)));
    }
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Color.lerp(garden.rest, garden.sandBright, light)!;
    final leaf = arch(15, 51);
    canvas
      ..drawRRect(arch(30, 76), Paint()..color = _dark)
      ..drawRRect(arch(30, 76), frame)
      ..drawRRect(
          leaf,
          Paint()
            ..color = Color.lerp(
                garden.rest.withValues(alpha: .22), garden.sandBright, light)!)
      ..drawRRect(leaf, frame)
      ..drawLine(foot.translate(9, -26), foot.translate(9, -20), frame);
  }

  void _walker(Canvas canvas, Offset at) {
    _glow(canvas, at, 46, .95);
    canvas
      ..drawCircle(at, 10, Paint()..color = garden.sandBright)
      ..drawCircle(at, 5, Paint()..color = garden.lampInk);
  }

  /// The way off the road, in stones, to where the order lies.
  void _wayOut(Canvas canvas, int last) {
    final from = _RoadShape.places[last];
    final to = _RoadShape.exitOf(last);
    final middle = Offset(from.dx + (to.dx - from.dx) * .35, to.dy);
    final stone = Paint()..color = garden.back.withValues(alpha: .8);
    const stones = 8;
    for (var at = 1; at < stones; at++) {
      final t = at / stones, u = 1 - t;
      canvas.drawCircle(from * (u * u) + middle * (2 * u * t) + to * (t * t),
          2 + 1.2 * t, stone);
    }
    _glow(canvas, to, 34, .5, colour: garden.back);
    canvas.drawCircle(
        to,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = garden.back);
  }

  @override
  bool shouldRepaint(_GardenPainter old) =>
      old.lit != lit ||
      old.endsAfter != endsAfter ||
      old.garden != garden ||
      old.isRtl != isRtl;
}
