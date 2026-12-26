import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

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

/// The days, the hours, the minutes and the seconds that are left, each in a cell of its own.
class ThemeClock extends StatelessWidget {
  const ThemeClock({
    super.key,
    required this.left,
    required this.ink,
    required this.quiet,
    required this.cell,
    this.hasSeconds = true,
    this.hasDays = true,
    this.isSmall = false,
  });

  final Duration left;

  /// The colour of the numbers, of the words under them, and of the ground both stand on.
  final Color ink;
  final Color quiet;
  final Color cell;
  final bool hasSeconds;
  final bool hasDays;

  /// Whether it stands beside other words, and is not the point of its section.
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final units = [
      if (hasDays) ('days', left.inDays),
      ('hours', left.inHours % 24),
      ('minutes', left.inMinutes % 60),
      if (hasSeconds) ('seconds', left.inSeconds % 60),
    ];

    return MergeSemantics(
      child: Directionality(
        // A clock is read from the left in every language.
        textDirection: TextDirection.ltr,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (unit, count) in units)
              Container(
                constraints: BoxConstraints(minWidth: isSmall ? 54 : 62),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                    color: cell, borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Text('$count'.padLeft(2, '0'),
                      style: TextStyle(
                          color: ink,
                          fontSize: isSmall ? 15 : 24,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                  Text(getTranslated(unit, context) ?? '',
                      style: TextStyle(
                          color: quiet, fontSize: isSmall ? 10.5 : 12)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}
