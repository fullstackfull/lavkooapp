import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a customer holds with the shop, money or points, and what they can do with it: the one lamp
/// card of its page.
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

  static const double _figure = 52;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = look.garden.lampCardInk;
    final quiet = textMedium.copyWith(fontSize: 14, height: 1.5, color: ink);

    return LavkooPane(
      kind: PaneKind.lamp,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      padding: const EdgeInsets.fromLTRB(22, 14, 14, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [
            Expanded(child: Text(label, style: quiet)),
            if (corner case final corner?)
              IconTheme.merge(data: IconThemeData(color: ink), child: corner),
          ]),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                LavkooMoney(amount, size: _figure, color: ink),
                if (unit case final unit?) ...[
                  const SizedBox(width: 10),
                  Text(unit,
                      style: textBold.copyWith(
                          fontSize: 17, height: 1.4, color: ink)),
                ],
              ],
            ),
          ),
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, end: 8),
            child: DefaultTextStyle.merge(style: quiet, child: note),
          ),
        if (action case final action?)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LavkooButton(
                look: look,
                label: action,
                icon: Icon(actionIcon ?? Icons.add_rounded, size: 20),
                color: ink,
                textColor: look.garden.lampCard.colors.first,
                air: 22,
                onTap: onAction,
              ),
            ),
          ),
      ]),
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
    final look = LavkooLook.of(context);

    return MergeSemantics(
      child: LavkooRow(
        icon: entry.icon ??
            (entry.isIn ? Icons.south_west_rounded : Icons.north_east_rounded),
        title: entry.title,
        // The time keeps its own direction beside the word.
        subtitle: '${getTranslated(entry.isIn ? 'credit' : 'debit', context)}'
            ' \u2068${DateConverter.timeOf(entry.when)}\u2069',
        trailing: LavkooMoney(
          // The sign stands before the number in both directions of reading.
          '\u2066${entry.isIn ? '+' : '−'}${entry.amount}\u2069',
          size: 17,
          weight: FontWeight.w600,
          color: entry.isIn ? look.garden.good : look.palette.text,
        ),
      ),
    );
  }
}
