import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/refund/domain/models/return_told.dart';
import 'package:syriapharmacy/features/refund/widgets/second_look_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What happens with a request beside its answer: how much of it, how to send it, where the parcel is, and a second look at a refusal.
class ReturnToldWidget extends StatelessWidget {
  const ReturnToldWidget(this.told,
      {super.key,
      required this.lineQuantity,
      this.isApproved = false,
      this.onAsked});

  final ReturnTold told;
  final int? lineQuantity;

  /// Whether what the shop wrote with its yes says how to send it.
  final bool isApproved;

  /// After a second look was asked for; null where none may be asked from here.
  final VoidCallback? onAsked;

  @override
  Widget build(BuildContext context) {
    final instructions = isApproved ? told.instructions?.trim() ?? '' : '';
    final facts = [
      if (told.quantity case final quantity? when quantity != lineQuantity)
        LavkooFact(getTranslated('pieces_that_go_back', context)!, '$quantity'),
      if (told.isExchange)
        LavkooFact(
            getTranslated('wanted_for_it', context)!,
            [
              getTranslated('another_one_of_it', context)!,
              if (told.variant case final variant?) '\u2068$variant\u2069',
            ].join(' ')),
      if (told.exchangeOrderId case final order?)
        LavkooFact(getTranslated('sent_with_order', context)!,
            numbered(context, order)),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (facts.isNotEmpty)
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: Column(children: facts)),
      if (told.parcel != null || instructions.isNotEmpty) ...[
        LavkooHeading(getTranslated('the_parcel_you_send_back', context)!),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (instructions.isNotEmpty) ...[
              Text(instructions,
                  style: textRegular.copyWith(
                      fontSize: 16,
                      height: 1.65,
                      color: LavkooLook.of(context).palette.text)),
              const SizedBox(height: 14),
            ],
            if (told.parcel case final parcel?) _Parcel(parcel),
          ]),
        ),
      ],
      if (told.secondLook case final look?)
        _SecondLook(look, onAsk: _ask(context, look)),
    ]);
  }

  VoidCallback? _ask(BuildContext context, SecondLook look) {
    final id = told.id;
    if (!look.mayBeAsked || onAsked == null || id == null) return null;

    return () async {
      final isAsked = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
              builder: (_) => SecondLookWidget(refundId: id, look: look)));
      if (isAsked ?? false) onAsked!();
    };
  }
}

class _Parcel extends StatelessWidget {
  const _Parcel(this.parcel);

  final ReturnParcel parcel;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooSteps(steps: [
          for (final (place, name) in const [
            'the_shop_waits_for_it',
            'on_its_way_to_the_shop',
            'arrived_at_the_shop',
          ].indexed)
            LavkooStep(
                title: place == parcel.reached
                    ? parcel.step
                    : getTranslated(name, context)!,
                isDone: place <= parcel.reached,
                hasFailed: parcel.isTurnedAway && place == parcel.reached),
        ]),
        LavkooFact(getTranslated('return_reference', context)!,
            '\u2068${parcel.reference}\u2069'),
        if (parcel.carrier case final carrier?)
          LavkooFact(getTranslated('carrier_of_the_return', context)!,
              '\u2068$carrier\u2069'),
        if (parcel.number case final number?)
          LavkooFact(getTranslated('tracking_id', context)!, '',
              child: SelectableText(number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                  style: textBold.copyWith(
                      fontSize: 15,
                      color: LavkooLook.of(context).palette.text))),
      ]);
}

class _SecondLook extends StatelessWidget {
  const _SecondLook(this.look, {this.onAsk});

  final SecondLook look;
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) {
    if (look.message == null && onAsk == null) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;
    final said =
        textRegular.copyWith(fontSize: 15, height: 1.65, color: palette.text);
    final until = DateTime.tryParse(look.until ?? '');

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('a_second_look', context)!),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: look.message == null
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                    [
                      getTranslated('the_platform_can_look_again', context)!,
                      if (until != null)
                        '${getTranslated('until', context)} ${DateConverter.dayOf(until)}',
                    ].join(' '),
                    style: said),
                const SizedBox(height: 14),
                CustomButton(
                    buttonText:
                        getTranslated('ask_the_platform_to_look', context),
                    onTap: onAsk),
              ])
            : LavkooSteps(steps: [
                LavkooStep(
                    title: getTranslated('you_said', context)!,
                    isDone: true,
                    child: Text(look.message!, style: said)),
                if (look.shopAnswer case final answer?)
                  LavkooStep(
                      title: getTranslated('the_shop_said', context)!,
                      isDone: true,
                      child: Text(answer, style: said)),
                LavkooStep(
                    title: getTranslated(
                        look.isOpen
                            ? 'the_platform_is_looking'
                            : 'the_platform_has_looked',
                        context)!,
                    isDone: !look.isOpen),
              ]),
      ),
    ]);
  }
}
