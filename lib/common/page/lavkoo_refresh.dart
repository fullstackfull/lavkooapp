import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_spring.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// A page that is read again when it is pulled down. The two rings of the shop come out from under
/// its header, larger once the hand may let go, and link until the answer is there.
class LavkooRefresh extends StatefulWidget {
  const LavkooRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.from = 0,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  /// How far under the top of the page the rings come out: the foot of its header.
  final double from;

  @override
  State<LavkooRefresh> createState() => _LavkooRefreshState();
}

class _LavkooRefreshState extends State<LavkooRefresh> {
  RefreshIndicatorStatus? _status;

  static const double _size = 52;

  /// Smaller while letting go would do nothing yet.
  static const double _halfWay = .72;

  bool get _isOut => switch (_status) {
        null ||
        RefreshIndicatorStatus.done ||
        RefreshIndicatorStatus.canceled =>
          false,
        _ => true,
      };

  void _follow(RefreshIndicatorStatus? status) {
    if (!mounted) return;
    if (status == RefreshIndicatorStatus.armed) LavkooTouch.light();
    setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          RefreshIndicator.noSpinner(
            onRefresh: widget.onRefresh,
            onStatusChange: _follow,
            child: widget.child,
          ),
          Positioned(
            top: widget.from,
            left: 0,
            right: 0,
            child: IgnorePointer(child: Center(child: _rings(context))),
          ),
        ],
      );

  Widget _rings(BuildContext context) {
    final time = LavkooMotion.of(context).duration * .7;

    return AnimatedOpacity(
      opacity: _isOut ? 1 : 0,
      duration: time,
      child: AnimatedSlide(
        offset: Offset(0, _isOut ? .3 : 0),
        duration: time,
        curve: LavkooSpring.tight,
        child: AnimatedScale(
          scale: _status == RefreshIndicatorStatus.drag ? _halfWay : 1,
          duration: time,
          curve: LavkooSpring.tight,
          child: LavkooRoundPlate(
            size: _size,
            isLit: true,
            // They run only while there is something to wait for.
            child: _isOut
                ? LavkooRings(
                    width: 30, color: LavkooLook.of(context).garden.lampInk)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
