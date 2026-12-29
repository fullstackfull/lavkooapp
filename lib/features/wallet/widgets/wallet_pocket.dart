import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// The front of the wallet, sewn along its edge, with a card standing in it. The card comes up out of it once.
class WalletPocket extends StatelessWidget {
  const WalletPocket({super.key, required this.card, required this.front});

  final Widget card;

  /// What stands on the front, under the seam.
  final Widget front;

  static const double _card = 178;
  static const double _hidden = 46;
  static const PocketOutline _outline = PocketOutline();

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final motion = LavkooMotion.of(context);

    return Stack(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: motion.distance > 0 ? 1 : 0, end: 0),
          duration: motion.duration * 2,
          curve: motion.curve,
          builder: (context, below, card) => Transform.translate(
              offset: Offset(0, below * (_card - _hidden) * .7), child: card),
          child: SizedBox(height: _card, child: card),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: _card - _hidden),
        child: LavkooStage(
          outline: _outline,
          padding: EdgeInsets.zero,
          light: const StageLight(at: .5, floor: 1.1, spread: .7, strength: .7),
          child: CustomPaint(
            painter: _SeamPainter(night.garden.sand.withValues(alpha: .55)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 46, 20, 20),
              child: SizedBox(width: double.infinity, child: front),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _SeamPainter extends CustomPainter {
  const _SeamPainter(this.thread);

  final Color thread;

  static const double _stitch = 6;
  static const double _between = 4.5;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = thread
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    final seam = WalletPocket._outline.edgeOf(Offset.zero & size, inset: 10);
    for (final run in seam.computeMetrics()) {
      for (var at = 0.0; at < run.length; at += _stitch + _between) {
        canvas.drawPath(run.extractPath(at, at + _stitch), line);
      }
    }
  }

  @override
  bool shouldRepaint(_SeamPainter old) => old.thread != thread;
}
