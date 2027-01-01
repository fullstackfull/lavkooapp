import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/pay_later_mark.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// Every payment of every company, one under the other: today, then the rest with their days, how many, the total, the fees, how long and
/// where the terms are read.
class PlansSheet extends StatelessWidget {
  const PlansSheet({super.key, required this.companies});

  final List<PayLaterCompany> companies;

  static Future<void> show(
          BuildContext context, List<PayLaterCompany> companies) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PlansSheet(companies: companies),
      );

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated(
            companies.length == 1
                ? 'pay_plan_how_it_works'
                : 'pay_plan_compare_the_plans',
            context),
        note: getTranslated(
            'pay_plan_the_provider_decides_when_you_pay', context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, company) in companies.indexed) ...[
              if (index > 0) const SizedBox(height: 12),
              _WholePlan(company: company),
            ],
          ]),
        ),
      );
}

class _WholePlan extends StatelessWidget {
  const _WholePlan({required this.company});

  final PayLaterCompany company;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    String words(String key) => getTranslated(key, context)!;

    return LavkooPane(
      kind: PaneKind.inset,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: PayLaterMark(company)),
        ),
        const SizedBox(height: 8),
        _Fact(words('pay_plan_today'), company.first.amount, isStrong: true),
        for (final payment in company.later)
          _Fact(payment.day ?? words('pay_plan_then'), payment.amount),
        Divider(height: 18, color: look.garden.line),
        _Fact(words('pay_plan_number_of_payments'), company.number),
        _Fact(words('pay_plan_total'), company.total),
        _Fact(words('pay_plan_fees'), company.fees),
        _Fact(words('pay_plan_length'),
            company.lasts ?? words('pay_plan_the_provider_does_not_say')),
        if (company.termsToRead case final terms?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  padding: EdgeInsets.zero,
                  foregroundColor: look.palette.text),
              onPressed: () => unawaited(
                  launchUrl(terms, mode: LaunchMode.externalApplication)),
              child: Text(words('pay_plan_read_the_terms'),
                  style: textBold.copyWith(
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                      color: look.palette.text)),
            ),
          )
        else
          _Fact(words('pay_plan_terms'),
              words('pay_plan_the_provider_does_not_say')),
      ]),
    );
  }
}

/// A line of the plan. What is told of each stands at the end of its line, so that the amounts lie under each other.
class _Fact extends StatelessWidget {
  const _Fact(this.name, this.value, {this.isStrong = false});

  final String name;
  final String value;
  final bool isStrong;

  @override
  Widget build(BuildContext context) => LavkooFact(name, value,
      isStrong: isStrong,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        heightFactor: 1,
        child: Text(value,
            textAlign: TextAlign.end,
            textDirection: directionOf(value),
            style: textBold.copyWith(
                fontSize: isStrong ? 18 : 15,
                color: LavkooLook.of(context).palette.text)),
      ));
}
