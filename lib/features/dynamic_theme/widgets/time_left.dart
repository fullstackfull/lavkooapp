import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// Draws something by how long there is until a moment, and once more when the moment comes.
class TimeLeft extends StatefulWidget {
  const TimeLeft({
    super.key,
    required this.until,
    required this.builder,
    this.isCounting = false,
  });

  /// Null for what has no end.
  final DateTime? until;

  /// Whether every second is drawn, for a clock.
  final bool isCounting;

  /// Given null where there is no end, and nothing or less once the moment is over.
  final Widget Function(BuildContext context, Duration? left) builder;

  @override
  State<TimeLeft> createState() => _TimeLeftState();
}

class _TimeLeftState extends State<TimeLeft> {
  Timer? _next;

  Duration? get _left => widget.until?.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void didUpdateWidget(TimeLeft old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until || old.isCounting != widget.isCounting) {
      _wait();
    }
  }

  void _wait() {
    _next?.cancel();
    final left = _left;
    if (left == null || left <= Duration.zero) return;

    const second = Duration(seconds: 1);
    _next = Timer(widget.isCounting && left > second ? second : left, () {
      if (mounted) setState(_wait);
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _left);
}

/// The days, the hours, the minutes and the seconds that are left: thin figures over their words,
/// with two small dots between them as on any clock.
class ThemeClock extends StatelessWidget {
  const ThemeClock({
    super.key,
    required this.left,
    required this.ink,
    required this.quiet,
    this.label,
    this.hasSeconds = true,
    this.hasDays = true,
    this.size = 40,
  });

  /// Beside other words, where it is not the point of its section, and in a strip.
  static const double small = 30;
  static const double smallest = 22;

  final Duration left;

  /// The colour of the figures, and of the words under them.
  final Color ink;
  final Color quiet;

  /// What it counts to, for who hears it.
  final String? label;
  final bool hasSeconds;
  final bool hasDays;

  /// Of its figures.
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final units = [
      if (hasDays) ('daysLabel', left.inDays),
      ('hours', left.inHours % 24),
      ('minutes', left.inMinutes % 60),
      if (hasSeconds) ('seconds', left.inSeconds % 60),
    ];

    return MergeSemantics(
      child: Semantics(
        label: label,
        child: Directionality(
          // A clock is read from the left in every language.
          textDirection: TextDirection.ltr,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final (place, (unit, count)) in units.indexed) ...[
                if (place > 0) _dots(),
                ConstrainedBox(
                  constraints: BoxConstraints(minWidth: size * 1.7),
                  child: Column(children: [
                    Text('$count'.padLeft(2, '0'),
                        style: look.figure(size, color: ink)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(getTranslated(unit, context) ?? '',
                          style: TextStyle(
                              color: quiet, fontSize: 13, height: 1.3)),
                    ),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  /// Beside the figures, and not beside the words under them.
  Widget _dots() => Padding(
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(children: [
          for (var dot = 0; dot < 2; dot++)
            Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                  color: ink.withValues(alpha: .45), shape: BoxShape.circle),
            ),
        ]),
      );
}
