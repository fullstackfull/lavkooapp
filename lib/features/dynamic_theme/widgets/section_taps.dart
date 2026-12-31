import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';

/// Notices a tap anywhere in a section without taking it from what lies under the finger. A finger that scrolls is no tap.
class SectionTaps extends StatefulWidget {
  const SectionTaps({super.key, required this.section, required this.child});

  final ThemeSectionSchema section;
  final Widget child;

  @override
  State<SectionTaps> createState() => _SectionTapsState();
}

class _SectionTapsState extends State<SectionTaps> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    final section = widget.section.countedAs;
    if (section == null) return widget.child;

    return Listener(
      onPointerDown: (event) => _down = event.position,
      onPointerCancel: (_) => _down = null,
      onPointerUp: (event) {
        final down = _down;
        _down = null;
        if (down != null && (event.position - down).distance <= kTouchSlop) {
          AnalyticsReporter.sectionTapped(section,
              experiment: widget.section.experimentTag);
        }
      },
      child: widget.child,
    );
  }
}
