import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';

/// The opening of a shop that wears a look: the approved logo in ivory on the brand's deep green,
/// clear of everything, until the page behind it is there.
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
  late final AnimationController _arrival = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));
  late final AnimationController _leaving = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320));
  Timer? _wait;
  bool _isReadable = false;
  bool _isReady = false;

  static double _shown = 0;

  @override
  void initState() {
    super.initState();
    _arrival
      ..value = _shown
      ..addListener(() => _shown = _arrival.value);
    _leaving.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished?.call();
    });
    _wait = Timer(LavkooLaunch.least, () {
      _isReadable = true;
      _leave();
    });
    _listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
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
    if (_isReady && _isReadable && mounted) _leaving.forward();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _arrival.dispose();
    _leaving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return FadeTransition(
      opacity: ReverseAnimation(
          CurvedAnimation(parent: _leaving, curve: Curves.easeOut)),
      child: ColoredBox(
        color: LavkooLaunch.ground,
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _arrival, curve: Curves.easeOut),
            child: AnimatedBuilder(
              animation: _arrival,
              builder: (context, logo) => Transform.translate(
                offset: Offset(0,
                    10 * (1 - Curves.easeOutCubic.transform(_arrival.value))),
                child: logo,
              ),
              child: LavkooBrand(
                  height: (width * .23).clamp(64, 120), onDark: true),
            ),
          ),
        ),
      ),
    );
  }
}
