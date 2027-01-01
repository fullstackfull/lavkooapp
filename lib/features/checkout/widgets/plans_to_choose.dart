import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/plan_to_pay_by.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// The plans of the chosen company under its plate. None is chosen for the customer; without any, nothing stands here.
class PlansToChoose extends StatelessWidget {
  const PlansToChoose({super.key});

  @override
  Widget build(BuildContext context) {
    final CheckoutController checkout = context.watch<CheckoutController>();
    final plans = checkout.plansOfTheWay;
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;

    if (plans.isAsking) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
        child: Semantics(
            label: words('we_ask_the_company_for_its_plans'),
            child: const LavkooBones(
                child: Column(children: [
              LavkooBone(height: 96),
              SizedBox(height: 8),
              LavkooBone(height: 96),
            ]))),
      );
    }
    if (plans.plans.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 2, 28, 10),
          child: Text(words('choose_the_plan_you_pay_by'),
              style: tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
        ),
        for (final PlanToPayBy plan in plans.plans) ...[
          LavkooChoice(
            title: plan.line,
            subtitle: <String>[
              '${words('pay_plan_total')} ${inOnePiece(plan.total)}',
              plan.feesLine,
              if (plan.decides case final String decides) decides,
              if (plan.until case final String until)
                '${words('until')} $until',
            ].where((String one) => one.isNotEmpty).join('\n'),
            isChosen: plan == plans.chosen,
            margin: const EdgeInsets.fromLTRB(28, 0, 28, 8),
            onTap: () => checkout.choosePlan(plan),
          ),
          if (plan.terms case final Uri terms)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                    onPressed: () => unawaited(
                        launchUrl(terms, mode: LaunchMode.externalApplication)),
                    child: Text(words('pay_plan_read_the_terms'))),
              ),
            ),
        ],
      ]),
    );
  }
}
