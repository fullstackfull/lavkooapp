import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The way something comes into place: a look lets it rise, a section may ask for another.
enum Entrance {
  none,
  fade,
  rise,
  zoom;

  static Entrance of(String? name) =>
      values.where((entrance) => entrance.name == name).firstOrNull ?? rise;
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
    this.entrance = Entrance.rise,
  });

  final Widget child;
  final int index;
  final MotionFeature feature;
  final Axis axis;
  final Entrance entrance;

  @override
  State<LavkooReveal> createState() => _LavkooRevealState();
}

class _LavkooRevealState extends State<LavkooReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this);

  /// Every scroll it is carried by. A grid that is laid out whole inside the page never moves
  /// itself; the page around it does.
  final List<ScrollPosition> _pages = [];
  bool _isSeen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isSeen) return;
    _leavePages();
    var page = Scrollable.maybeOf(context, axis: Axis.vertical);
    while (page != null) {
      _pages.add(page.position..addListener(_scrolled));
      page = Scrollable.maybeOf(page.context, axis: Axis.vertical);
    }
    if (widget.entrance == Entrance.none ||
        !LavkooMotion.of(context).allows(widget.feature)) {
      _show(Duration.zero);
    }
  }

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
    if (_isSeen || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    if (box.localToGlobal(Offset.zero).dy < MediaQuery.sizeOf(context).height) {
      // What comes back from above has been seen before.
      final isComingBack = _pages
          .any((page) => page.userScrollDirection == ScrollDirection.forward);
      _show(isComingBack ? Duration.zero : LavkooMotion.of(context).duration);
    }
  }

  void _show(Duration time) {
    _isSeen = true;
    _leavePages();
    if (time == Duration.zero) {
      _clock.value = 1;
      return;
    }

    final wait = LavkooMotion.of(context).startOf(widget.index);
    final whole = wait + time;
    _start = wait.inMicroseconds / whole.inMicroseconds;
    _clock
      ..duration = whole
      ..forward();
  }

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
    final way = motion.distance *
        (widget.axis == Axis.horizontal &&
                Directionality.of(context) == TextDirection.rtl
            ? -1
            : 1);

    return _WhenPainted(
      onPaint: _isSeen ? null : _look,
      child: AnimatedBuilder(
        animation: _clock,
        child: widget.child,
        builder: (context, child) {
          final time = ((_clock.value - _start) / (1 - _start)).clamp(0.0, 1.0);
          final left = widget.entrance == Entrance.rise
              ? way * (1 - motion.curve.transform(time))
              : 0.0;
          final size = widget.entrance == Entrance.zoom && motion.distance > 0
              ? .95 + .05 * motion.curve.transform(time)
              : 1.0;

          return Opacity(
            opacity: Curves.easeOut.transform(time),
            alwaysIncludeSemantics: true,
            child: Transform.translate(
              offset: widget.axis == Axis.vertical
                  ? Offset(0, left)
                  : Offset(left, 0),
              child: Transform.scale(scale: size, child: child),
            ),
          );
        },
      ),
    );
  }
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
