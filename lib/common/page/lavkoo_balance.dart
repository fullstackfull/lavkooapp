import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a customer holds with the shop, money or points, and what they can do with it.
class LavkooBalance extends StatelessWidget {
  const LavkooBalance({
    super.key,
    required this.label,
    required this.amount,
    this.unit,
    this.note,
    this.action,
    this.actionIcon,
    this.onAction,
    this.corner,
  });

  final String label;
  final String amount;
  final String? unit;
  final Widget? note;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  /// What stands beside [label], at the end of its line.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    // A dark page's primary is pale: the plate stays the deep one there.
    final ground = look.isDark ? palette.surfaceAlt : palette.primary;
    final ink = look.isDark ? palette.text : palette.onPrimary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: look.cardCorners,
            boxShadow: look.softShadow(look.shape.shadow)),
        child: ClipRRect(
          borderRadius: look.cardCorners,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: look.glow(ground)),
            child: Stack(children: [
              PositionedDirectional(
                end: -34,
                bottom: -20,
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: .08,
                    child: SvgPicture.asset(
                        LavkooBrand.assetFor(onDark: true, isMonogram: true),
                        width: 190,
                        matchTextDirection: false),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Row(children: [
                        Expanded(
                          child: Text(label,
                              style: textMedium.copyWith(
                                  fontSize: 14,
                                  color: ink.withValues(alpha: .86))),
                        ),
                        if (corner != null) corner!,
                      ]),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: amount),
                        if (unit case final unit?)
                          TextSpan(
                              text: '  $unit',
                              style: textMedium.copyWith(
                                  fontSize: 16, color: ink)),
                      ]),
                      style: tajawalBlack.copyWith(
                          fontSize: 38, height: 1.25, color: ink),
                    ),
                    if (note case final note?) ...[
                      const SizedBox(height: 6),
                      DefaultTextStyle.merge(
                          style: textRegular.copyWith(
                              fontSize: 13, color: ink.withValues(alpha: .86)),
                          child: note),
                    ],
                    if (action case final action?) ...[
                      const SizedBox(height: 18),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FilledButton.icon(
                          onPressed: onAction,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    look.shape.radiusButton.clamp(0, 24))),
                          ),
                          icon: Icon(actionIcon ?? Icons.add_rounded, size: 20),
                          label: Text(action,
                              style: textBold.copyWith(
                                  fontSize: 14, color: palette.onAccent)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Something that came in or went out.
class LavkooEntry {
  const LavkooEntry(
      {required this.title,
      required this.amount,
      required this.when,
      required this.isIn,
      this.icon});

  final String title;

  /// Without its sign: that is said by [isIn].
  final String amount;
  final DateTime when;
  final bool isIn;
  final IconData? icon;
}

/// What came in and what went out, the days one under the other.
class LavkooLedger extends StatelessWidget {
  const LavkooLedger({super.key, required this.entries});

  final List<LavkooEntry> entries;

  @override
  Widget build(BuildContext context) {
    final days = <DateTime, List<LavkooEntry>>{};
    for (final entry in entries) {
      (days[DateUtils.dateOnly(entry.when)] ??= []).add(entry);
    }

    return Column(children: [
      for (final MapEntry(key: day, value: entries) in days.entries)
        LavkooRows(
          title: _day(context, day),
          children: [for (final entry in entries) _Entry(entry)],
        ),
    ]);
  }

  static String _day(BuildContext context, DateTime day) {
    final ago = DateUtils.dateOnly(DateTime.now()).difference(day).inDays;
    return switch (ago) {
      0 => getTranslated('today', context)!,
      1 => getTranslated('yesterday', context)!,
      _ => DateConverter.dayOf(day),
    };
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry);

  final LavkooEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return MergeSemantics(
      child: LavkooRow(
        icon: entry.icon ??
            (entry.isIn ? Icons.south_west_rounded : Icons.north_east_rounded),
        title: entry.title,
        subtitle: '${getTranslated(entry.isIn ? 'credit' : 'debit', context)}'
            ' · ${DateConverter.timeOf(entry.when)}',
        trailing: Text(
          // The sign stands before the number in both directions of reading.
          '\u2066${entry.isIn ? '+' : '−'}${entry.amount}\u2069',
          style: tajawalHeavy.copyWith(
              fontSize: 15, color: entry.isIn ? palette.success : palette.text),
        ),
      ),
    );
  }
}
