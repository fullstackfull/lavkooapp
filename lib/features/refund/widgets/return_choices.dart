import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_stepper.dart';
import 'package:syriapharmacy/features/refund/domain/models/return_form.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How many go back, whether the money or another one is wanted for them, and which of the shop's reasons it is. Each only where the shop offers it.
class ReturnChoices extends StatelessWidget {
  const ReturnChoices(
      {super.key,
      required this.form,
      required this.choice,
      required this.onChange});

  final ReturnForm form;
  final ReturnChoice choice;
  final ValueChanged<ReturnChoice> onChange;

  static const _inside = EdgeInsets.symmetric(horizontal: 16);

  ReturnChoice _with(
          {int? pieces,
          String? reason,
          bool? isExchange,
          String? Function()? variant}) =>
      ReturnChoice(
          pieces: pieces ?? choice.pieces,
          reason: reason ?? choice.reason,
          isExchange: isExchange ?? choice.isExchange,
          variant: variant == null ? choice.variant : variant());

  @override
  Widget build(BuildContext context) {
    final pieces = choice.pieces ?? form.piecesLeft ?? 1;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (form.mayBeSplit) ...[
        LavkooHeading(getTranslated('how_many_go_back', context)!),
        Padding(
          padding: _inside.copyWith(bottom: 18),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: 170,
              child: LavkooStepper(
                look: LavkooLook.of(context),
                quantity: pieces,
                isRemoving: false,
                isBusy: false,
                onLess: pieces > 1
                    ? () => onChange(_with(pieces: pieces - 1))
                    : null,
                onMore: pieces < form.piecesLeft!
                    ? () => onChange(_with(pieces: pieces + 1))
                    : null,
              ),
            ),
          ),
        ),
      ],
      if (form.exchange.isNotEmpty) ...[
        LavkooHeading(getTranslated('what_would_you_like_for_it', context)!),
        LavkooChoice(
            title: getTranslated('the_money_back', context)!,
            isChosen: !choice.isExchange,
            onTap: () => onChange(_with(isExchange: false))),
        LavkooChoice(
            title: getTranslated('another_one_of_it', context)!,
            isChosen: choice.isExchange,
            onTap: () => onChange(_with(
                isExchange: true, variant: () => form.exchange.first.variant))),
        if (choice.isExchange && form.exchange.length > 1)
          Padding(
            padding: _inside.copyWith(bottom: 18),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final kind in form.exchange)
                LavkooChip(kind.label,
                    isOn: kind.variant == choice.variant,
                    onTap: () => onChange(_with(variant: () => kind.variant))),
            ]),
          )
        else
          const SizedBox(height: 8),
      ],
      if (form.reasons.isNotEmpty) ...[
        LavkooHeading(getTranslated('why_does_it_go_back', context)!),
        Padding(
          padding: _inside.copyWith(bottom: 18),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final reason in form.reasons)
              LavkooChip(reason.label,
                  isOn: reason.code == choice.reason,
                  onTap: () => onChange(_with(reason: reason.code))),
          ]),
        ),
      ],
    ]);
  }
}
