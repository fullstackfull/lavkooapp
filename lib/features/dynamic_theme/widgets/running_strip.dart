import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A row that runs past without an end, and stands still under a finger.
///
/// Where nothing moves by itself, because the customer asked their phone or the merchant their
/// theme for that, it is an ordinary row that is swiped.
class RunningStrip extends StatefulWidget {
  const RunningStrip({
    super.key,
    required this.time,
    required this.children,
    this.times = 1,
    this.isReversed = false,
    this.label,
  });

  /// How long the row takes to run past once.
  final Duration time;
  final List<Widget> children;

  /// How often the row is repeated, so that a short one fills the page.
  final int times;
  final bool isReversed;

  /// What the whole row is called to whoever hears it, where its things are not named one by one.
  final String? label;

  @override
  State<RunningStrip> createState() => _RunningStripState();
}

class _RunningStripState extends State<RunningStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _round = AnimationController(vsync: this);
  bool _isHeld = false;
  bool _runs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(RunningStrip old) {
    super.didUpdateWidget(old);
    _start();
  }

  void _start() {
    _runs = LavkooMotion.of(context).allowsAutoplay;
    if (!_runs || _isHeld) {
      _round.stop();
    } else if (!_round.isAnimating || _round.duration != widget.time) {
      _round
        ..duration = widget.time
        ..repeat();
    }
  }

  void _hold(bool isHeld) {
    _isHeld = isHeld;
    _start();
  }

  @override
  void dispose() {
    _round.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_runs) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: widget.children),
      );
    }

    final whole = Tween(
        begin: Offset(widget.isReversed ? -.5 : 0, 0),
        end: Offset(widget.isReversed ? 0 : -.5, 0));

    return Semantics(
      label: widget.label,
      container: true,
      excludeSemantics: widget.label != null,
      // Under a finger it stands still, so that what is pressed is what was meant.
      child: Listener(
        onPointerDown: (_) => _hold(true),
        onPointerUp: (_) => _hold(false),
        onPointerCancel: (_) => _hold(false),
        child: LayoutBuilder(
          builder: (context, room) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: SlideTransition(
              position: whole.animate(_round),
              textDirection: Directionality.of(context),
              child: RepaintBoundary(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var half = 0; half < 2; half++)
                    ExcludeSemantics(
                      excluding: half > 0,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: room.maxWidth),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            for (var time = 0; time < widget.times; time++)
                              ...widget.children,
                          ],
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
