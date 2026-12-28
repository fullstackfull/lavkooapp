import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A month of days to choose a stretch of them from: from the first one touched to the second.
class CustomCalendarWidget extends StatefulWidget {
  const CustomCalendarWidget(
      {super.key, required this.onSubmit, this.initDateRange});

  final PickerDateRange? initDateRange;
  final ValueChanged<PickerDateRange?> onSubmit;

  @override
  State<CustomCalendarWidget> createState() => _CustomCalendarWidgetState();
}

class _CustomCalendarWidgetState extends State<CustomCalendarWidget> {
  late PickerDateRange? _range = widget.initDateRange;

  static const double _month = 340;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    TextStyle day(Color colour) =>
        textMedium.copyWith(fontSize: 15, color: colour);

    return LavkooSheet(
      title: getTranslated('date_range', context),
      trailing: LavkooRoundButton(
          icon: Icons.close_rounded,
          label: getTranslated('cancel', context)!,
          onTap: () => Navigator.of(context).pop()),
      action: CustomButton(
          buttonText: getTranslated('ok', context),
          onTap: _range?.startDate == null
              ? null
              : () {
                  widget.onSubmit(_range);
                  Navigator.of(context).pop();
                }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          height: _month,
          child: SfDateRangePicker(
            initialSelectedRange: widget.initDateRange,
            onSelectionChanged: (now) {
              if (now.value case final PickerDateRange range) {
                setState(() => _range = range);
              }
            },
            selectionMode: DateRangePickerSelectionMode.range,
            view: DateRangePickerView.month,
            backgroundColor: Colors.transparent,
            headerHeight: 52,
            headerStyle: DateRangePickerHeaderStyle(
                textAlign: TextAlign.center,
                backgroundColor: Colors.transparent,
                textStyle:
                    tajawalBlack.copyWith(fontSize: 18, color: palette.text)),
            showNavigationArrow: true,
            monthViewSettings: DateRangePickerMonthViewSettings(
                viewHeaderHeight: 34,
                dayFormat: Localizations.localeOf(context).languageCode == 'ar'
                    ? 'EEEEE'
                    : 'EEE',
                viewHeaderStyle: DateRangePickerViewHeaderStyle(
                    textStyle: textBold.copyWith(
                        fontSize: 13, color: palette.mutedText))),
            monthCellStyle: DateRangePickerMonthCellStyle(
                textStyle: day(palette.text),
                todayTextStyle: day(palette.primary)),
            yearCellStyle: DateRangePickerYearCellStyle(
                textStyle: day(palette.text),
                todayTextStyle: day(palette.primary)),
            selectionTextStyle: day(palette.onPrimary),
            rangeTextStyle: day(palette.text),
            todayHighlightColor: palette.primary,
            startRangeSelectionColor: palette.primary,
            endRangeSelectionColor: palette.primary,
            rangeSelectionColor: look.garden.strongFill,
          ),
        ),
      ),
    );
  }
}
