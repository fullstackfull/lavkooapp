import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_entries.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/models/loyalty_point_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// When points came and went, as a diary: the date large at its margin, and what happened on that day beside it.
class PointsDiary extends StatelessWidget {
  const PointsDiary({super.key, required this.entries});

  final List<LoyaltyPointList> entries;

  static const double margin = 74;

  @override
  Widget build(BuildContext context) {
    final days = entriesByDay([
      for (final one in entries)
        LavkooEntry(
          title: getTranslated(one.transactionType ?? '', context)!,
          amount: _number((one.credit ?? 0) > 0 ? one.credit : one.debit),
          when: DateTime.parse(one.createdAt!),
          isIn: (one.credit ?? 0) > 0,
        ),
    ]);

    return Column(children: [
      for (final MapEntry(key: day, value: entries) in days.entries)
        _Day(day, entries),
    ]);
  }

  static String _number(double? points) => points == null
      ? '0'
      : points == points.roundToDouble()
          ? points.toStringAsFixed(0)
          : '$points';
}

class _Day extends StatelessWidget {
  const _Day(this.day, this.entries);

  final DateTime day;
  final List<LavkooEntry> entries;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
          border: Border(top: BorderSide(color: look.garden.line))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: PointsDiary.margin,
          child: MergeSemantics(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${day.day}',
                  style: look.figure(38, color: look.palette.text)),
              Text(DateConverter.monthOf(day),
                  style: textBold.copyWith(
                      fontSize: 13.5,
                      height: 1.4,
                      color: look.garden.sandText)),
            ]),
          ),
        ),
        Expanded(
          child: Column(children: [for (final entry in entries) _Line(entry)]),
        ),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.entry);

  final LavkooEntry entry;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(entry.title,
                  style: textBold.copyWith(
                      fontSize: 15, height: 1.4, color: look.palette.text)),
              Text('\u2068${DateConverter.timeOf(entry.when)}\u2069',
                  style: textRegular.copyWith(
                      fontSize: 13,
                      height: 1.5,
                      color: look.palette.mutedText)),
            ]),
          ),
          const SizedBox(width: 12),
          LavkooMoney(
              // The sign stands before the number in both directions of reading.
              '\u2066${entry.isIn ? '+' : '−'}${entry.amount}\u2069',
              size: 28,
              color: entry.isIn ? look.garden.good : look.palette.text),
        ]),
      ),
    );
  }
}

/// The diary before the shop has answered.
class PointsDiaryBones extends StatelessWidget {
  const PointsDiaryBones({super.key});

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var day = 0; day < 4; day++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(children: [
                const SizedBox(
                    width: PointsDiary.margin,
                    child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: LavkooBone(width: 46, height: 46))),
                Expanded(child: LavkooBone.line(16, share: .7)),
                const SizedBox(width: 24),
                const LavkooBone(width: 54, height: 24),
              ]),
            ),
        ]),
      );
}
