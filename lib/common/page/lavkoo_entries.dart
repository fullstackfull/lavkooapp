import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Something that came in or went out.
class LavkooEntry {
  const LavkooEntry(
      {required this.title,
      required this.amount,
      required this.when,
      required this.isIn});

  final String title;

  /// Without its sign: that is said by [isIn].
  final String amount;
  final DateTime when;
  final bool isIn;
}

/// What happened, by the day it happened on where the reader is.
Map<DateTime, List<LavkooEntry>> entriesByDay(List<LavkooEntry> entries) {
  final days = <DateTime, List<LavkooEntry>>{};
  for (final entry in entries) {
    (days[DateUtils.dateOnly(entry.when.toLocal())] ??= []).add(entry);
  }
  return days;
}

/// A day as it is spoken of: today, yesterday, or by its date.
String dayInWords(BuildContext context, DateTime day) {
  final ago = DateUtils.dateOnly(DateTime.now())
      .difference(DateUtils.dateOnly(day))
      .inDays;
  return switch (ago) {
    0 => getTranslated('today', context)!,
    1 => getTranslated('yesterday', context)!,
    _ => DateConverter.dayOf(day),
  };
}
