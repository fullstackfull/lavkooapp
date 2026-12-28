import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// What fills the whole screen and is put away by pulling it down: it goes with the hand, becomes smaller, and either goes away or
/// springs back to its place.
class LavkooPulledAway extends StatefulWidget {
  const LavkooPulledAway(
      {super.key,
      required this.child,
      required this.onGone,
      this.isHeld = false});

  final Widget child;
  final VoidCallback onGone;

  /// Whether the hand does something else with it now, such as walk about in a picture it enlarged.
  final bool isHeld;

  @override
  State<LavkooPulledAway> createState() => _LavkooPulledAwayState();
}

class _LavkooPulledAwayState extends State<LavkooPulledAway> {
  static const double _far = 110;
  static const double _fast = 700;
  static const double _smaller = 1800;

  double _pulled = 0;
  bool _isInHand = false;

  void _pull(DragUpdateDetails hand) => setState(() {
        _isInHand = true;
        _pulled = (_pulled + hand.delta.dy).clamp(0, double.infinity);
      });

  void _let(DragEndDetails hand) {
    if (_pulled > _far || hand.velocity.pixelsPerSecond.dy > _fast) {
      return widget.onGone();
    }
    _back();
  }

  void _back() => setState(() {
        _isInHand = false;
        _pulled = 0;
      });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onVerticalDragUpdate: widget.isHeld ? null : _pull,
        onVerticalDragEnd: widget.isHeld ? null : _let,
        onVerticalDragCancel: widget.isHeld ? null : _back,
        child: LavkooFollow(
          to: _pulled,
          time: _isInHand
              ? Duration.zero
              : LavkooMotion.of(context).duration * .7,
          builder: (context, at, _) => Transform.translate(
            offset: Offset(0, at),
            child: Transform.scale(
                scale: 1 - (at / _smaller).clamp(0, .2), child: widget.child),
          ),
        ),
      );
}
