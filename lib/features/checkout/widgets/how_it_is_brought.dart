import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/way_of_delivery.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Which carrier brings each part of the basket, and when. Nothing stands here unless the shop offers it.
class HowItIsBrought extends StatelessWidget {
  const HowItIsBrought({super.key, required this.basket});

  final List<CartModel> basket;

  @override
  Widget build(BuildContext context) {
    final CheckoutController checkout = context.watch<CheckoutController>();
    final delivery = checkout.deliveryOfTheParts;
    if (delivery.parts.isEmpty) return const SizedBox.shrink();

    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;
    void choose(PartToBring part, int way, String? time) =>
        unawaited(delivery.choose(part, way: way, time: time));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(words('how_would_you_like_it_brought')),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Text(words('the_price_of_delivery_stays_the_same'),
            style: textRegular.copyWith(
                fontSize: 14, height: 1.5, color: palette.mutedText)),
      ),
      if (delivery.isNotOfferedAnyMore)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Semantics(
              liveRegion: true,
              child: Text(words('this_way_of_delivery_is_not_offered_any_more'),
                  style: textMedium.copyWith(
                      fontSize: 14, height: 1.5, color: palette.warning))),
        ),
      for (final PartToBring part in delivery.parts) ...[
        if (delivery.parts.length > 1 && _shopOf(part) != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(keptApart(_shopOf(part)!),
                style:
                    tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
          ),
        LavkooChoice(
            title: words('the_shop_chooses_for_me'),
            subtitle: words('the_shop_chooses_for_me_text'),
            isChosen: delivery.wayOf(part) == 0,
            onTap: () => choose(part, 0, null)),
        for (final WayOfDelivery way in part.ways) ...[
          LavkooChoice(
              title: way.name,
              subtitle: _toldOf(way, words),
              isChosen: delivery.wayOf(part) == way.id,
              onTap: () => choose(part, way.id, delivery.timeOf(part))),
          if (way.points.isNotEmpty && delivery.wayOf(part) == way.id)
            LavkooFold(
                title: words('places_of_the_carrier_in_your_city'),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(words('the_carrier_tells_you_which_place'),
                          style: textRegular.copyWith(
                              fontSize: 13.5,
                              height: 1.5,
                              color: palette.mutedText)),
                      for (final PointOfACarrier point in way.points)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                              <String>[point.name, point.address, point.hours]
                                  .where((String one) => one.isNotEmpty)
                                  .map(keptApart)
                                  .join('\n'),
                              style: textRegular.copyWith(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: palette.text)),
                        ),
                    ])),
        ],
        if (part.times.isNotEmpty && delivery.wayOf(part) != 0)
          LavkooFold(
              title: words('the_time_you_would_like'),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(words('the_time_you_would_like_hint'),
                          style: textRegular.copyWith(
                              fontSize: 13.5,
                              height: 1.5,
                              color: palette.mutedText)),
                    ),
                    LavkooChoice(
                        margin: const EdgeInsets.only(bottom: 8),
                        title: words('any_time'),
                        isChosen: delivery.timeOf(part) == null,
                        onTap: () => choose(part, delivery.wayOf(part), null)),
                    for (final TimeOfDelivery time in part.times)
                      LavkooChoice(
                          margin: const EdgeInsets.only(bottom: 8),
                          title: time.day == null
                              ? inOnePiece(time.hours)
                              : DateConverter.dayOf(time.day!),
                          subtitle:
                              time.day == null ? null : inOnePiece(time.hours),
                          isChosen: delivery.timeOf(part) == time.key,
                          onTap: () =>
                              choose(part, delivery.wayOf(part), time.key)),
                  ])),
      ],
      const SizedBox(height: 8),
    ]);
  }

  static String? _toldOf(WayOfDelivery way, String Function(String) words) {
    final String told = <String>[
      if (way.promisedOn case final DateTime day)
        '${words('expected_on')} ${DateConverter.dayOf(day)}'
      else if (way.workingDays case (final String from, final String to))
        words('from_to_working_days')
            .replaceAll('{from}', from)
            .replaceAll('{to}', to),
      if (way.isCollected) words('you_collect_it_from_a_place_of_the_carrier'),
      if (!way.takesCash) words('only_when_you_pay_now'),
    ].join('\n');
    return told.isEmpty ? null : told;
  }

  String? _shopOf(PartToBring part) {
    final String? name = basket
        .where((CartModel line) => line.cartGroupId == part.cartGroupId)
        .firstOrNull
        ?.shopInfo;
    return (name ?? '').isEmpty ? null : name;
  }
}
