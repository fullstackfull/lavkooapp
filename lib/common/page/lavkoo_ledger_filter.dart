import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_calendar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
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

  static const List<String> _kinds = ['all', 'debit', 'credit'];

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    String day(DateTime? moment) => moment == null
        ? 'dd-mm-yyyy'
        : DateConverter.dateStringMonthYear(moment);

    return LavkooSheet(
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _title(context, 'filter_by'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final one in _kinds)
              LavkooChip(getTranslated(one, context)!,
                  isOn: one == kind, onTap: () => onKind(one)),
          ]),
          _title(context, 'date_range'),
          InkWell(
            borderRadius: look.innerCorners,
            onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                child: SizedBox(
                  height: 400,
                  child: CustomCalendarWidget(
                    initDateRange: PickerDateRange(start, end),
                    onSubmit: (range) =>
                        onDates(range?.startDate, range?.endDate),
                  ),
                ),
              ),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: look.innerCorners),
              child: Row(children: [
                Expanded(
                  child: Text('${day(start)}  –  ${day(end)}',
                      style: textMedium.copyWith(
                          fontSize: 14,
                          color: start == null && end == null
                              ? palette.mutedText
                              : palette.text)),
                ),
                Icon(Icons.calendar_month_outlined,
                    size: 20, color: palette.primary),
              ]),
            ),
          ),
          _title(context, 'earn_by'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final one in sources)
              LavkooChip(getTranslated(one, context) ?? one,
                  isOn: chosen.contains(one), onTap: () => onSource(one)),
          ]),
          const SizedBox(height: 6),
        ]),
      ),
    );
  }

  Widget _title(BuildContext context, String key) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 10),
        child: Text(getTranslated(key, context)!,
            style: textBold.copyWith(
                fontSize: 14, color: LavkooLook.of(context).palette.mutedText)),
      );
}
