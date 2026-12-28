import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The way something comes into place: a look lets it rise, a section may ask for another.
enum Entrance {
  none,
  fade,
  rise,
  zoom,
  blur,
  wipe;

  static Entrance of(String? name) =>
      values.where((entrance) => entrance.name == name).firstOrNull ?? rise;
}

/// Where something that rises or is uncovered is on its way to, as the page is read.
enum EntranceWay {
  up,
  down,
  forward,
  backward;

  static EntranceWay of(String? name) =>
      values.where((way) => way.name == name).firstOrNull ?? up;
}

/// How one section asks to come into place, in the measures the website moves it by.
///
/// It is the merchant's own word for this section, so it plays where the theme lets nothing else
/// come in; a theme that stands still, and a phone that asks for less movement, are still obeyed.
@immutable
class Arrival {
  const Arrival({
    required this.entrance,
    this.way = EntranceWay.up,
    this.power = 1,
    this.time,
    this.wait = Duration.zero,
    this.curve,
    this.isAtOnce = false,
    this.isAgain = false,
    this.isTogether = false,
  });

  final Entrance entrance;
  final EntranceWay way;

  /// How far it travels, grows or clears: 1 is the middle measure.
  final double power;

  /// Null is the theme's own.
  final Duration? time;
  final Duration wait;
  final Curve? curve;

  /// It plays as the page opens, without waiting for the scroll that brings it on screen.
  final bool isAtOnce;

  /// It plays each time it comes on screen, and not only the first.
  final bool isAgain;

  /// The section comes as one, and not its heading first and what it holds one after another.
  final bool isTogether;

  static const double _travel = 34;
  static const double _shrink = .09;
  static const double _haze = 12;
}

/// Something that comes into place once, as it first comes on screen.
///
/// What is lower down a page waits for the scroll that brings it in. The child is built, laid out
/// and read aloud from the start: only the way it is painted changes.
class LavkooReveal extends StatefulWidget {
  const LavkooReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.feature = MotionFeature.reveal,
    this.axis = Axis.vertical,
  }) : arrival = null;

  /// [child] coming in the way its section asks.
  const LavkooReveal.asked({
    super.key,
    required Arrival this.arrival,
    required this.child,
    this.index = 0,
  })  : feature = MotionFeature.reveal,
        axis = Axis.vertical;

  final Widget child;
  final int index;
  final MotionFeature feature;
  final Axis axis;
  final Arrival? arrival;

  @override
  State<LavkooReveal> createState() => _LavkooRevealState();
}

class _LavkooRevealState extends State<LavkooReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this);

  /// Every scroll it is carried by. A grid that is laid out whole inside the page never moves
  /// itself; the page around it does.
  final List<ScrollPosition> _pages = [];

  /// The row it stands in that is swiped, where it stands in one.
  ScrollPosition? _rail;
  bool _isSeen = false;

  Arrival? get _arrival => widget.arrival;

  bool get _isAgain => _arrival?.isAgain ?? false;

  bool _mayMove(LavkooMotion motion) => switch (_arrival) {
        null => motion.allows(widget.feature),
        Arrival(entrance: Entrance.none) => false,
        _ => motion.duration > Duration.zero,
      };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = LavkooMotion.of(context);
    if (!_mayMove(motion)) {
      _show(Duration.zero);
      return;
    }
    if (_isSeen && !_isAgain) return;
    _rail = Scrollable.maybeOf(context, axis: Axis.horizontal)?.position;
    _leavePages();
    var page = Scrollable.maybeOf(context, axis: Axis.vertical);
    while (page != null) {
      _pages.add(page.position..addListener(_scrolled));
      page = Scrollable.maybeOf(page.context, axis: Axis.vertical);
    }
    if (!_isSeen && (_arrival?.isAtOnce ?? false)) _show(_timeOf(motion));
  }

  Duration _timeOf(LavkooMotion motion) =>
      motion.isReduced ? motion.duration : _arrival?.time ?? motion.duration;

  bool _isAsking = false;

  /// A scroll is told of before the frame that moves anything.
  void _scrolled() {
    if (_isAsking) return;
    _isAsking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isAsking = false;
      _look();
    });
  }

  /// Whether any of it is on screen, asked after a frame has put it somewhere.
  void _look() {
    if (!mounted || (_isSeen && !_isAgain)) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;

    if (_isAgain) {
      final isOnScreen = top < screen && top + box.size.height > 0;
      if (_isSeen && !isOnScreen) {
        setState(() => _isSeen = false);
        _clock.value = 0;
      } else if (!_isSeen && isOnScreen) {
        _show(_timeOf(LavkooMotion.of(context)));
      }
      return;
    }

    if (top < screen) {
      // What comes back from above has been seen before, and what a finger draws in from the side
      // is simply there.
      final isThere = _pages.any(
              (page) => page.userScrollDirection == ScrollDirection.forward) ||
          (_rail?.isScrollingNotifier.value ?? false);
      _show(isThere ? Duration.zero : _timeOf(LavkooMotion.of(context)));
    }
  }

  void _show(Duration time) {
    _isSeen = true;
    if (!_isAgain || time == Duration.zero) _leavePages();
    if (time == Duration.zero) {
      _clock.value = 1;
      return;
    }

    final wait = _waitOf(LavkooMotion.of(context));
    final whole = wait + time;
    _start = wait.inMicroseconds / whole.inMicroseconds;
    _clock
      ..duration = whole
      ..forward(from: 0);
  }

  Duration _waitOf(LavkooMotion motion) => switch (_arrival) {
        final asked? when !motion.isReduced =>
          asked.wait + motion.stagger * widget.index.clamp(0, 8),
        _ => motion.startOf(widget.index),
      };

  void _leavePages() {
    for (final page in _pages) {
      page.removeListener(_scrolled);
    }
    _pages.clear();
  }

  double _start = 0;

  @override
  void dispose() {
    _leavePages();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return _WhenPainted(
      onPaint: _isSeen ? null : _look,
      child: AnimatedBuilder(
        animation: _clock,
        child: widget.child,
        builder: (context, child) {
          final time = ((_clock.value - _start) / (1 - _start)).clamp(0.0, 1.0);
          return switch (_arrival) {
            null => _rising(motion, time, child!),
            final asked => _asked(asked, motion, time, child!),
          };
        },
      ),
    );
  }

  Widget _rising(LavkooMotion motion, double time, Widget child) {
    final isMirrored = widget.axis == Axis.horizontal &&
        Directionality.of(context) == TextDirection.rtl;
    final left = motion.distance *
        (isMirrored ? -1 : 1) *
        (1 - motion.curve.transform(time));

    return Opacity(
      opacity: Curves.easeOut.transform(time),
      alwaysIncludeSemantics: true,
      child: Transform.translate(
        offset:
            widget.axis == Axis.vertical ? Offset(0, left) : Offset(left, 0),
        child: child,
      ),
    );
  }

  /// The same boxes stand around [child] from the first frame to the last, so what it holds is
  /// never built anew as it comes to rest.
  Widget _asked(Arrival asked, LavkooMotion motion, double time, Widget child) {
    final entrance = motion.isReduced ? Entrance.fade : asked.entrance;
    final done = (asked.curve ?? motion.curve).transform(time);
    final left = 1 - done;
    final isResting = time == 1;
    final onwards = Directionality.of(context) == TextDirection.rtl ? -1 : 1;

    final moved = switch (entrance) {
      Entrance.rise => Transform.translate(
          offset: switch (asked.way) {
                EntranceWay.up => const Offset(0, 1),
                EntranceWay.down => const Offset(0, -1),
                EntranceWay.forward => Offset(-1.0 * onwards, 0),
                EntranceWay.backward => Offset(1.0 * onwards, 0),
              } *
              (Arrival._travel * asked.power * left),
          child: child,
        ),
      Entrance.zoom => Transform.scale(
          scale: 1 - Arrival._shrink * asked.power * left, child: child),
      Entrance.blur => ImageFiltered(
          enabled: !isResting,
          imageFilter: ui.ImageFilter.blur(
            sigmaX: Arrival._haze * asked.power * left,
            sigmaY: Arrival._haze * asked.power * left,
            tileMode: TileMode.decal,
          ),
          child: child,
        ),
      Entrance.wipe => ClipRect(
          clipBehavior: isResting ? Clip.none : Clip.hardEdge,
          clipper: _Uncovered(way: asked.way, onwards: onwards, share: done),
          child: child,
        ),
      Entrance.fade || Entrance.none => child,
    };

    return Opacity(
      opacity: entrance == Entrance.wipe
          ? 1
          : asked.curve == null
              ? Curves.easeOut.transform(time)
              : done.clamp(0, 1),
      alwaysIncludeSemantics: true,
      child: moved,
    );
  }
}

/// The [share] of a thing that is uncovered already.
class _Uncovered extends CustomClipper<Rect> {
  const _Uncovered(
      {required this.way, required this.onwards, required this.share});

  final EntranceWay way;
  final int onwards;
  final double share;

  @override
  Rect getClip(Size size) {
    final wide = size.width * share;
    final high = size.height * share;
    final fromLeft = (way == EntranceWay.forward) == (onwards == 1);
    return switch (way) {
      EntranceWay.up =>
        Rect.fromLTRB(0, size.height - high, size.width, size.height),
      EntranceWay.down => Rect.fromLTRB(0, 0, size.width, high),
      _ when fromLeft => Rect.fromLTRB(0, 0, wide, size.height),
      _ => Rect.fromLTRB(size.width - wide, 0, size.width, size.height),
    };
  }

  @override
  bool shouldReclip(_Uncovered old) =>
      old.share != share || old.way != way || old.onwards != onwards;
}

/// Says that its child was painted, once the frame that painted it is over: a page that shortens
/// brings what was below it on screen without any scroll.
class _WhenPainted extends SingleChildRenderObjectWidget {
  const _WhenPainted({required this.onPaint, required super.child});

  final VoidCallback? onPaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWhenPainted(onPaint);

  @override
  void updateRenderObject(
          BuildContext context, _RenderWhenPainted renderObject) =>
      renderObject.onPaint = onPaint;
}

class _RenderWhenPainted extends RenderProxyBox {
  _RenderWhenPainted(this.onPaint);

  VoidCallback? onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    if (onPaint case final tell?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => tell());
    }
  }
}
