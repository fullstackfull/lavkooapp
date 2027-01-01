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

/// Every plan of every company, one under the other: today, then the rest with their days, how many, the total, the fees, how long and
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
            companies.length == 1 && companies.single.plans.length < 2
                ? 'pay_plan_how_it_works'
                : 'pay_plan_compare_the_plans',
            context),
        note: getTranslated(
            'pay_plan_the_provider_decides_when_you_pay', context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, (company, plan)) in [
              for (final company in companies)
                if (company.plans.isEmpty)
                  (company, null)
                else
                  for (final plan in company.plans) (company, plan)
            ].indexed) ...[
              if (index > 0) const SizedBox(height: 12),
              _WholePlan(company: company, plan: plan),
            ],
          ]),
        ),
      );
}

class _WholePlan extends StatelessWidget {
  const _WholePlan({required this.company, required this.plan});

  final PayLaterCompany company;

  /// Null where the company shows its plans only while one pays.
  final PayLaterPlan? plan;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    String words(String key) => getTranslated(key, context)!;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: look.palette.mutedText);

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
        if (plan case final plan?) ...[
          _Fact(words('pay_plan_today'), plan.first.amount, isStrong: true),
          if (plan.areLaterAlike && plan.later.first.day == null)
            _Fact(
                [words('pay_plan_then'), plan.laterNumber, plan.rhythm]
                    .nonNulls
                    .join(' · '),
                plan.later.first.amount)
          else
            for (final payment in plan.later)
              _Fact(payment.day ?? words('pay_plan_then'), payment.amount),
          Divider(height: 18, color: look.garden.line),
          _Fact(words('pay_plan_number_of_payments'), plan.number),
          _Fact(words('pay_plan_total'), plan.total),
          _Fact(words('pay_plan_fees'), plan.fees),
          _Fact(words('pay_plan_length'),
              plan.lasts ?? words('pay_plan_the_provider_does_not_say')),
          if (plan.until case final day?) _Fact(words('pay_plan_until'), day),
        ] else
          Text(words('pay_plan_see_the_plans_when_you_pay'), style: quiet),
        if (plan?.decides case final decides?) Text(decides, style: quiet),
        if (plan?.terms ?? company.terms case final terms?)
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
