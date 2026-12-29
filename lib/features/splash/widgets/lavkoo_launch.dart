import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/splash/widgets/logo_place.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The opening of the app: the approved logo in ivory on the brand's deep green, clear of everything. A light runs once along its two
/// rings. When the page behind it is there, the night lifts and the logo goes to where that page has it.
///
/// It takes over from the platform's own launch screen on the same colour, waits for the app and
/// never for itself: once the page is ready and the logo has been readable for a moment, it goes.
///
/// Without [appReady] it stays: that is the wait for the shop's settings, before there is any page
/// to open. The logo that has arrived there is standing already when the next one takes over.
class LavkooLaunch extends StatefulWidget {
  const LavkooLaunch({super.key, this.appReady, this.onFinished});

  final Future<void>? appReady;
  final VoidCallback? onFinished;

  static const Color ground = Color(0xFF063523);
  static const Duration least = Duration(milliseconds: 600);

  @override
  State<LavkooLaunch> createState() => _LavkooLaunchState();
}

class _LavkooLaunchState extends State<LavkooLaunch>
    with TickerProviderStateMixin {
  static const Duration _lifting = Duration(milliseconds: 320);
  static const Duration _goingToItsPlace = Duration(milliseconds: 620);

  late final AnimationController _arrival = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 950));
  late final AnimationController _leaving =
      AnimationController(vsync: this, duration: _lifting);

  /// It is there at once, and only its light takes its time.
  late final Animation<double> _shows = CurvedAnimation(
      parent: _arrival, curve: const Interval(0, .4, curve: Curves.easeOut));
  Timer? _wait;
  bool _isReadable = false;
  bool _isReady = false;
  LogoPlaceState? _goal;

  static double _shown = 0;

  @override
  void initState() {
    super.initState();
    _arrival
      ..value = _shown
      ..addListener(() => _shown = _arrival.value);
    _leaving.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      _goal?.release();
      widget.onFinished?.call();
    });
    _wait = Timer(LavkooLaunch.least, () {
      _isReadable = true;
      _leave();
    });
    _listen();
  }

  bool get _isStill => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isStill) {
      _arrival.value = 1;
    } else if (!_arrival.isCompleted && !_arrival.isAnimating) {
      _arrival.forward();
    }
  }

  Future<void> _listen() async {
    if (widget.appReady == null) return;
    await widget.appReady;
    if (!mounted) return;
    _isReady = true;
    _leave();
  }

  void _leave() {
    if (!_isReady || !_isReadable || !mounted) return;
    final goal = _isStill ? null : LogoPlace.now;
    if (goal != null) {
      setState(() => _goal = goal..hold());
      _leaving.duration = _goingToItsPlace;
    }
    _leaving.forward();
  }

  @override
  void dispose() {
    _wait?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) => _goal?.release());
    _arrival.dispose();
    _leaving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final height = (width * .23).clamp(64.0, 120.0);
    final hasGoal = _goal != null;
    final logo = LavkooBrand(height: height, onDark: true);
    final night = FadeTransition(
      opacity: ReverseAnimation(CurvedAnimation(
          parent: _leaving,
          curve: hasGoal
              ? const Interval(.1, .7, curve: Curves.easeInOut)
              : Curves.easeOut)),
      child: const ColoredBox(color: LavkooLaunch.ground),
    );

    return Stack(fit: StackFit.expand, children: [
      night,
      if (hasGoal)
        AnimatedBuilder(
          animation: _leaving,
          builder: (context, _) => _onItsWay(height),
        )
      else
        FadeTransition(
          opacity: ReverseAnimation(
              CurvedAnimation(parent: _leaving, curve: Curves.easeOut)),
          child: Center(
            child: FadeTransition(
              opacity: _shows,
              child: AnimatedBuilder(
                animation: _arrival,
                builder: (context, logo) => Transform.translate(
                  offset: Offset(0, 10 * (1 - _shows.value)),
                  child: _RingLight(at: _arrival.value, child: logo!),
                ),
                child: logo,
              ),
            ),
          ),
        ),
    ]);
  }

  /// The logo between the middle of the screen and the place the page has for it, and from ivory to the colour it has there.
  Widget _onItsWay(double height) {
    final goal = _goal!;
    final from = Rect.fromCenter(
        center: MediaQuery.sizeOf(context).center(Offset.zero),
        width: height * LavkooBrand.shape,
        height: height);
    final way = Curves.easeInOutCubic.transform(_leaving.value);
    final place = Rect.lerp(from, goal.where ?? from, way)!;
    final turned = const Interval(.36, .6).transform(way);

    return Stack(children: [
      Positioned.fromRect(
        rect: place,
        child: FittedBox(
          child: Stack(children: [
            Opacity(
                opacity: 1 - turned,
                child: LavkooBrand(height: height, onDark: true)),
            Opacity(
                opacity: turned,
                child: LavkooBrand(height: height, onDark: goal.widget.onDark)),
          ]),
        ),
      ),
    ]);
  }
}

/// The light that runs along the two rings of the logo, once, while [at] goes from 0 to 1. It lies on the letters themselves and nowhere
/// else.
class _RingLight extends StatelessWidget {
  const _RingLight({required this.at, required this.child});

  final double at;
  final Widget child;

  /// Where the middles of the rings stand in the drawing of the logo, how large they are, and how wide the light is, as parts of it.
  static const Rect _rings = Rect.fromLTRB(.602, .05, .985, .63);
  static const double _wide = .17;
  static const double _begins = .3;

  static final Path _run = Path()
    ..moveTo(.5, .5)
    ..cubicTo(.44, .22, .36, 0, .25, 0)
    ..cubicTo(-.08, 0, -.08, 1, .25, 1)
    ..cubicTo(.36, 1, .44, .78, .5, .5)
    ..cubicTo(.56, .22, .64, 0, .75, 0)
    ..cubicTo(1.08, 0, 1.08, 1, .75, 1)
    ..cubicTo(.64, 1, .56, .78, .5, .5);

  @override
  Widget build(BuildContext context) {
    final run = (at - _begins) / (1 - _begins);
    if (run <= 0 || run >= 1) return child;
    final way = _run.computeMetrics().first;
    final here = way.getTangentForOffset(way.length * run)!.position;
    final place = Alignment((_rings.left + here.dx * _rings.width) * 2 - 1,
        (_rings.top + here.dy * _rings.height) * 2 - 1);
    final sand = LavkooLook.of(context).night.garden.sand;

    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (box) => RadialGradient(
        center: place,
        radius: _wide * LavkooBrand.shape,
        colors: [sand, sand.withValues(alpha: 0)],
        stops: const [.35, 1],
      ).createShader(box),
      child: child,
    );
  }
}
