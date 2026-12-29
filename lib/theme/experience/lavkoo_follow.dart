import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Something that stands at [to] and goes there on a spring whenever that changes. Sent elsewhere
/// on its way, it goes on from where it is and as fast as it was.
class LavkooFollow extends StatefulWidget {
  const LavkooFollow({
    super.key,
    required this.to,
    required this.time,
    required this.builder,
  });

  final double to;

  /// How long a way takes, about. Without any time it is there at once.
  final Duration time;

  /// Is told where it stands and how far it goes in a second at that pace.
  final Widget Function(BuildContext context, double at, double speed) builder;

  @override
  State<LavkooFollow> createState() => _LavkooFollowState();
}

class _LavkooFollowState extends State<LavkooFollow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _place =
      AnimationController.unbounded(vsync: this, value: widget.to);

  /// A breath of life in its arrival.
  static const double _bounce = .14;

  @override
  void didUpdateWidget(LavkooFollow old) {
    super.didUpdateWidget(old);
    if (old.to == widget.to) return;
    if (widget.time == Duration.zero) {
      _place.value = widget.to;
      return;
    }
    _place.animateWith(SpringSimulation(
      SpringDescription.withDurationAndBounce(
          duration: widget.time, bounce: _bounce),
      _place.value,
      widget.to,
      _place.velocity,
      snapToEnd: true,
    ));
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _place,
        builder: (context, _) => widget.builder(
            context, _place.value, _place.isAnimating ? _place.velocity : 0),
      );
}
