import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_calendar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_entries.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What to show of a list of movements: which way they went, when, and where they came from. The wallet and the points ask the same.
class LavkooLedgerFilter extends StatelessWidget {
  const LavkooLedgerFilter({
    super.key,
    required this.kind,
    required this.onKind,
    required this.start,
    required this.end,
    required this.onDates,
    required this.sources,
    required this.chosen,
    required this.onSource,
    required this.isLoading,
    required this.onClear,
    required this.onApply,
  });

  final String? kind;
  final ValueChanged<String> onKind;
  final DateTime? start;
  final DateTime? end;
  final void Function(DateTime? start, DateTime? end) onDates;
  final List<String> sources;
  final Iterable<String> chosen;
  final ValueChanged<String> onSource;
  final bool isLoading;
  final VoidCallback onClear;

  /// Null while nothing differs from what is shown already.
  final VoidCallback? onApply;

  static const List<String> _kinds = ['all', 'credit', 'debit'];

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('filter_data', context),
        trailing: LavkooRoundButton(
            icon: Icons.close_rounded,
            label: MaterialLocalizations.of(context).closeButtonTooltip,
            onTap: () => Navigator.of(context).pop()),
        action: Row(children: [
          Expanded(
              child: CustomButton(
                  isBorder: true,
                  buttonText: '${getTranslated('clear_filter', context)}',
                  onTap: () {
                    Navigator.pop(context);
                    onClear();
                  })),
          const SizedBox(width: 12),
          Expanded(
              child: CustomButton(
                  isLoading: isLoading,
                  buttonText: '${getTranslated('filter', context)}',
                  onTap: onApply == null
                      ? null
                      : () {
                          onApply!();
                          Navigator.pop(context);
                        })),
        ]),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _title(context, 'filter_by'),
          LavkooSegments(
            labels: [for (final one in _kinds) getTranslated(one, context)!],
            index: _kinds.indexOf(kind ?? 'all').clamp(0, _kinds.length - 1),
            onSelect: (index) => onKind(_kinds[index]),
            margin: const EdgeInsets.symmetric(horizontal: 16),
          ),
          _title(context, 'date_range'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Expanded(
                  child: _Day(
                      name: 'from', day: start, onTap: () => _choose(context))),
              const SizedBox(width: 10),
              Expanded(
                  child: _Day(
                      name: 'until', day: end, onTap: () => _choose(context))),
            ]),
          ),
          _title(context, 'earn_by'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 10, runSpacing: 10, children: [
              for (final one in sources)
                LavkooChip(sourceOfEntry(context, one),
                    isOn: chosen.contains(one), onTap: () => onSource(one)),
            ]),
          ),
          const SizedBox(height: 6),
        ]),
      );

  void _choose(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => CustomCalendarWidget(
          initDateRange: start == null ? null : PickerDateRange(start, end),
          onSubmit: (range) =>
              onDates(range?.startDate, range?.endDate ?? range?.startDate),
        ),
      );

  Widget _title(BuildContext context, String key) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        child: Text(getTranslated(key, context)!,
            style: textBold.copyWith(
                fontSize: 15, color: LavkooLook.of(context).palette.text)),
      );
}

/// One end of the stretch of days, or the way to choose it.
class _Day extends StatelessWidget {
  const _Day({required this.name, required this.day, required this.onTap});

  final String name;
  final DateTime? day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final day = this.day;

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.innerCorners),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(getTranslated(name, context)!,
            style: textMedium.copyWith(
                fontSize: 13.5, height: 1.4, color: look.palette.mutedText)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
              day == null
                  ? getTranslated('any_day', context)!
                  : DateConverter.dateStringMonthYear(day),
              style: textBold.copyWith(
                  fontSize: 16, height: 1.5, color: look.palette.text)),
        ),
      ]),
    );
  }
}
