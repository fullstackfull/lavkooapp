import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// What a deal is called, how long it still lasts and the way into it, on the look's own colour.
class DealPanel extends StatelessWidget {
  const DealPanel({
    super.key,
    required this.title,
    required this.button,
    required this.onTap,
    this.eyebrow,
    this.subtitle,
    this.endsAt,
    this.hasDays = true,
    this.isCentred = true,
    this.isBeside = false,
    this.child,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;

  /// Null where the clock is turned off, or the deal has no end.
  final DateTime? endsAt;

  /// Whether the clock counts days. A deal of one day has none.
  final bool hasDays;

  /// Whether [child] stands beside the words where the page is wide enough for both, and not
  /// always under them.
  final bool isBeside;
  final bool isCentred;
  final String button;
  final VoidCallback onTap;

  /// What stands in it with the words.
  final Widget? child;

  static const double _roomForBoth = 600;
  static const Color _ivory = Color(0xFFFFFDF7);
  static const Color _ink = Color(0xFF0B2E22);

  /// The look's own colour going into its darkest, under the letters the look puts on it.
  static LinearGradient _groundOf(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    return LinearGradient(
      colors: [
        look.palette.primary,
        Color.lerp(look.palette.primary,
            look.isDark ? Colors.white : const Color(0xFF1F5B47), .6)!,
      ],
      begin: AlignmentDirectional.bottomEnd,
      end: AlignmentDirectional.topStart,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final ink = look.palette.onPrimary;
    final isBeside = this.isBeside &&
        child != null &&
        MediaQuery.sizeOf(context).width >= _roomForBoth;
    final isCentred = this.isCentred && !isBeside;
    final aligned = isCentred ? TextAlign.center : TextAlign.start;

    Widget line(String text, double size,
            [FontWeight weight = FontWeight.w400]) =>
        Text(text,
            textAlign: aligned,
            textDirection: directionOf(text),
            style: TextStyle(
                color: ink, fontSize: size, height: 1.4, fontWeight: weight));

    final words = Column(
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (eyebrow case final eyebrow?) line(eyebrow, 14),
        Semantics(
            header: true,
            child: line(
                title, child == null ? 19 : 24, look.typography.headingWeight)),
        if (subtitle case final subtitle?) line(subtitle, 13),
        if (endsAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: TimeLeft(
              until: endsAt,
              isCounting: true,
              builder: (context, left) => left! <= Duration.zero
                  ? const SizedBox.shrink()
                  : MergeSemantics(
                      child: Semantics(
                        label: getTranslated('ends_in', context),
                        child: ThemeClock(
                          left: left,
                          ink: _ink,
                          quiet: _ink,
                          cell: _ivory,
                          hasDays: hasDays,
                          isSmall: true,
                        ),
                      ),
                    ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: IntrinsicWidth(
            child: LavkooButton(
              look: look,
              label: button,
              height: 48,
              color: look.palette.primary,
              rim: ink,
              air: 24,
              onTap: onTap,
            ),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: ClipRRect(
        borderRadius: look.innerCorners,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: _groundOf(context)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: SectionPart(
                child: isBeside
                    ? Row(children: [
                        Expanded(child: words),
                        const SizedBox(width: 24),
                        Flexible(child: child!),
                      ])
                    : Column(children: [
                        words,
                        if (child != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: child),
                      ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
