import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The ground a page stands on: the garden from its sky to its foot, with one field of light from
/// the lamp above and one from the leaves below.
///
/// It is drawn once and lies still; what the page holds scrolls over it.
class LavkooGround extends StatelessWidget {
  const LavkooGround({super.key, required this.child, this.look});

  final Widget child;

  /// The look it is drawn in; null is the page's own.
  final LavkooLook? look;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GroundPainter(
                  (look ?? LavkooLook.of(context)).garden,
                  screen: MediaQuery.sizeOf(context),
                ),
              ),
            ),
          ),
          child,
        ],
      );
}

/// Keeps [child] above the phone's own bar at the bottom of the screen and lets the ground go on
/// beneath that bar, so that no page ends in a strip of another colour.
class LavkooSafeGround extends StatefulWidget {
  const LavkooSafeGround({super.key, required this.child});

  final Widget child;

  /// How much of the screen the phone keeps for its own bar beneath every page.
  static double footOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Foot>()?.height ?? 0;

  @override
  State<LavkooSafeGround> createState() => _LavkooSafeGroundState();
}

class _LavkooSafeGroundState extends State<LavkooSafeGround> {
  final _worn = ValueNotifier<List<_Cover>>(const []);

  @override
  void dispose() {
    _worn.dispose();
    super.dispose();
  }

  /// Once the frame is drawn: whoever comes or goes says so while pages are being built.
  void _swap(_Cover? before, _Cover? after) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        _worn.value = [
          for (final cover in _worn.value)
            if (cover != before) cover,
          if (after != null) after,
        ];
      })
      ..ensureVisualUpdate();
  }

  /// What lies over the ground in the strip, the lowest first: from the page that is seen upwards
  /// its own colour, the dimming under what was laid over it, and the colour of that.
  Iterable<(Color, Animation<double>)> _layers() sync* {
    final open = LavkooOpenPages._open.value;
    final page = open.lastIndexWhere(LavkooOpenPages._hidesWhatIsBeneath);
    for (final cover in _worn.value) {
      if (!open.contains(cover.route)) yield cover.layer;
    }
    for (final route in open.skip(math.max(page, 0))) {
      if (route case PopupRoute(:final barrierColor?, :final animation?)) {
        yield (
          barrierColor,
          animation.drive(CurveTween(curve: route.barrierCurve))
        );
      }
      for (final cover in _worn.value) {
        if (cover.route == route) yield cover.layer;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final foot = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: LavkooLook.of(context).palette.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: foot,
            child: RepaintBoundary(
              child: Stack(fit: StackFit.expand, children: [
                const LavkooGroundPatch(isAtTheFoot: true, softEdge: 0),
                ListenableBuilder(
                  listenable: Listenable.merge([_worn, LavkooOpenPages._open]),
                  builder: (_, __) => Stack(fit: StackFit.expand, children: [
                    for (final (color, shown) in _layers())
                      FadeTransition(
                          opacity: shown, child: ColoredBox(color: color)),
                  ]),
                ),
              ]),
            ),
          ),
          // Only a film lies on its side, and it goes to all of the edges.
          SafeArea(
            top: false,
            left: false,
            right: false,
            child: _Foot(height: foot, strip: this, child: widget.child),
          ),
        ],
      ),
    );
  }
}

/// When the light of a page comes up: once that of the page beneath has gone out. The strip under the phone's own bar keeps to it too.
const Curve pageComesUp = Interval(.36, .88, curve: Curves.easeOut);

/// What stands on the foot of the screen in a colour of its own, a sheet or a dark page: the strip
/// under the phone's own bar wears that colour for as long as it is there.
class LavkooToTheEdge extends StatefulWidget {
  const LavkooToTheEdge({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<LavkooToTheEdge> createState() => _LavkooToTheEdgeState();
}

class _LavkooToTheEdgeState extends State<LavkooToTheEdge> {
  _LavkooSafeGroundState? _strip;
  _Cover? _cover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _strip = context.dependOnInheritedWidgetOfExactType<_Foot>()?.strip;
    _wear();
  }

  @override
  void didUpdateWidget(LavkooToTheEdge old) {
    super.didUpdateWidget(old);
    if (old.color != widget.color) _wear();
  }

  @override
  void dispose() {
    _strip?._swap(_cover, null);
    super.dispose();
  }

  /// Under another page the strip is that page's.
  void _wear() {
    final route = ModalRoute.of(context);
    final before = _cover;
    final isKnown = LavkooOpenPages._open.value.contains(route);
    _cover = isKnown || (route?.isCurrent ?? true)
        ? _Cover(widget.color, route)
        : null;
    _strip?._swap(before, _cover);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Cover {
  const _Cover(this.color, this.route);

  final Color color;
  final ModalRoute<Object?>? route;

  (Color, Animation<double>) get layer => (
        color,
        switch (route) {
          PageRoute(:final animation?) =>
            animation.drive(CurveTween(curve: pageComesUp)),
          _ => route?.animation ?? kAlwaysCompleteAnimation,
        }
      );
}

/// Tells the strip under the phone's own bar, which lies outside the pages, what is open over it:
/// the dimming behind a sheet or a question goes down to the edge of the glass that way. It watches
/// the navigator of the app.
class LavkooOpenPages extends NavigatorObserver {
  static final _open = ValueNotifier<List<Route<Object?>>>(const []);

  static bool _hidesWhatIsBeneath(Route<Object?> route) =>
      route is PageRoute && route.opaque;

  /// Once the frame is drawn: a page may be opened while others are being built.
  static void _change(void Function(List<Route<Object?>> open) change) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final open = [..._open.value];
        change(open);
        _open.value = open;
      })
      ..ensureVisualUpdate();
  }

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) =>
      _change((open) => open.add(route));

  /// A sheet is there until it has gone down, a page only until another one is asked for.
  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    void close() => _change((open) => open.remove(route));
    route is PopupRoute ? route.completed.whenComplete(close) : close();
  }

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) =>
      _change((open) => open.remove(route));

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) =>
      _change((open) {
        final at = oldRoute == null ? -1 : open.indexOf(oldRoute);
        if (at >= 0) open.removeAt(at);
        if (newRoute != null) open.insert(at < 0 ? open.length : at, newRoute);
      });
}

class _Foot extends InheritedWidget {
  const _Foot(
      {required this.height, required this.strip, required super.child});

  final double height;
  final _LavkooSafeGroundState strip;

  @override
  bool updateShouldNotify(_Foot old) => old.height != height;
}

/// The piece of the page's ground that lies behind a bar held at the top of the screen or at its
/// foot, so that what scrolls under the bar goes out in the ground and not behind a plate. Its edge
/// towards the page is soft.
class LavkooGroundPatch extends StatelessWidget {
  const LavkooGroundPatch({
    super.key,
    this.strength = 1,
    this.softEdge = softness,
    this.isAtTheFoot = false,
  });

  static const double softness = 18;

  /// Nothing at the top of the page, everything once the page runs beneath the bar.
  final double strength;
  final double softEdge;
  final bool isAtTheFoot;

  @override
  Widget build(BuildContext context) => strength == 0
      ? const SizedBox.expand()
      : IgnorePointer(
          child: Opacity(
            opacity: strength,
            child: Builder(
              builder: (place) => CustomPaint(
                painter: _PatchPainter(
                  LavkooLook.of(context).garden,
                  screen: MediaQuery.sizeOf(context),
                  softEdge: softEdge,
                  isAtTheFoot: isAtTheFoot,
                  top: () => _topOf(place),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );

  static double _topOf(BuildContext place) =>
      (place.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
}

@visibleForTesting
class GroundPainter extends CustomPainter {
  const GroundPainter(this.garden, {required this.screen});

  final GardenColors garden;

  /// The ground is as high as the screen, also where its page ends above a keyboard or the phone's
  /// own bar: so it lies still and goes on beneath them.
  final Size screen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _paintGround(
        canvas, Size(size.width, math.max(size.height, screen.height)), garden);
  }

  @override
  bool shouldRepaint(GroundPainter old) =>
      old.garden != garden || old.screen != screen;
}

class _PatchPainter extends CustomPainter {
  const _PatchPainter(
    this.garden, {
    required this.screen,
    required this.softEdge,
    required this.isAtTheFoot,
    required this.top,
  });

  final GardenColors garden;
  final Size screen;
  final double softEdge;
  final bool isAtTheFoot;

  /// How far down the screen the patch begins, known once it is laid out.
  final ValueGetter<double> top;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final whole = Offset.zero & size;
    canvas
      ..saveLayer(whole, Paint())
      ..save()
      ..clipRect(whole)
      ..translate(0, -top());
    _paintGround(canvas, screen, garden);
    canvas
      ..restore()
      // Beyond its edge too: a last row of dots it lies on only half would stay as a thin line.
      ..drawRect(
          whole.inflate(1),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = LinearGradient(
              begin: isAtTheFoot ? Alignment.topCenter : Alignment.bottomCenter,
              end: isAtTheFoot ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
              stops: [0, (softEdge / size.height).clamp(0.0, 1.0)],
            ).createShader(whole))
      ..restore();
  }

  @override
  bool shouldRepaint(_PatchPainter old) =>
      old.garden != garden ||
      old.screen != screen ||
      old.softEdge != softEdge ||
      old.isAtTheFoot != isAtTheFoot;
}

const double _middle = .46;

void _paintGround(Canvas canvas, Size size, GardenColors garden) {
  final page = Offset.zero & size;
  canvas.drawRect(
    page,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: garden.ground,
        stops: const [0, _middle, 1],
      ).createShader(page),
  );
  _paintLight(canvas, page, garden.lightAbove,
      centre: const Alignment(-.5, -1.12), reach: 1);
  _paintLight(canvas, page, garden.lightBelow,
      centre: const Alignment(.9, 1.06), reach: 1.05);
}

/// [reach] is measured in the width of the page.
void _paintLight(Canvas canvas, Rect page, Color light,
    {required Alignment centre, required double reach}) {
  canvas.drawRect(
    page,
    Paint()
      ..shader = RadialGradient(
        center: centre,
        radius: reach * page.width / page.shortestSide,
        colors: [
          light,
          light.withValues(alpha: light.a * .42),
          light.withValues(alpha: 0),
        ],
        stops: const [0, .45, 1],
      ).createShader(page),
  );
}
