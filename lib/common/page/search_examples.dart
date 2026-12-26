import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// What the empty field to search in says: the phrases the merchant wrote, one after the other, or
/// [usual] where there are none.
///
/// The first of them stays for whoever asked for less movement, and nothing changes while nobody is
/// looking.
class SearchExamples extends StatefulWidget {
  const SearchExamples({super.key, required this.usual, required this.builder});

  final String usual;
  final Widget Function(BuildContext context, String words) builder;

  static List<String> of(BuildContext context) => LavkooLook.of(context)
      .experience
      .search
      .examplesIn(Localizations.localeOf(context).languageCode);

  @override
  State<SearchExamples> createState() => _SearchExamplesState();
}

class _SearchExamplesState extends State<SearchExamples> {
  Timer? _timer;
  int _place = 0;
  List<String> _phrases = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final phrases = SearchExamples.of(context);
    if (!listEquals(phrases, _phrases)) _place = 0;
    _phrases = phrases;
    final isStill = _phrases.length < 2 ||
        LavkooMotion.of(context).duration == Duration.zero ||
        LavkooMotion.isReducedByDevice(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (isStill) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??=
          Timer.periodic(const Duration(milliseconds: 3600), (_) => _next());
    }
  }

  void _next() {
    if (!mounted || !WhileInSight.of(context)) return;
    setState(() => _place++);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context,
      _phrases.isEmpty ? widget.usual : _phrases[_place % _phrases.length]);
}
