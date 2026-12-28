import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order/widgets/order_road.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where the order stands, in a word and on its road; and where it left the road, what stopped it.
class OrderStateStage extends StatelessWidget {
  const OrderStateStage(this.order,
      {super.key, this.isDigital = false, this.canBeFollowed = false});

  final Orders order;

  /// Nothing of it is carried, so its road is shorter.
  final bool isDigital;

  /// Whether touching the road opens the page that tells of every station.
  final bool canBeFollowed;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final reached = OrderStage.reached(order.orderStatus);
    final hasEnded = reached == null;
    final isSoldAtTheCounter = order.orderType == 'POS';
    final cause = order.cause?.trim() ?? '';

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(getTranslated('your_order_is', context)!,
            style: textMedium.copyWith(
                fontSize: 14, height: 1.4, color: night.garden.secondInk)),
        Text(OrderStage.wordOf(context, order.orderStatus),
            style: tajawalBlack.copyWith(
                fontSize: 31,
                height: 1.3,
                color:
                    hasEnded ? night.garden.back : night.garden.sandBright)),
        for (final (name, day) in [
          ('order_date_details', order.createdAt),
          if (!hasEnded && reached < OrderStage.way.length)
            ('expected_arrival', order.expectedDeliveryDate),
        ])
          if (DateTime.tryParse(day ?? '') case final date?)
            Text(
                '${getTranslated(name, context)}: ${DateConverter.dayOf(date)}',
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.6, color: night.palette.text)),
        if (hasEnded && cause.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(cause,
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.5, color: night.palette.text)),
          ),
      ],
    );

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      light: hasEnded || isSoldAtTheCounter
          ? const StageLight(at: .82, floor: .86, spread: .46, strength: .8)
          : null,
      onTap: !canBeFollowed
          ? null
          : () => RouterHelper.getTrackingResultRoute(
              action: RouteAction.push, orderID: '${order.id}'),
      child: hasEnded || isSoldAtTheCounter
          ? Row(children: [
              Expanded(child: words),
              const SizedBox(width: 12),
              LavkooStill(
                  hasEnded ? LavkooScene.ringsApart : LavkooScene.bagFull,
                  size: 112),
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                words,
                const SizedBox(height: 4),
                OrderRoad(
                    reached: isDigital ? _reachedOnTheScreen(reached) : reached,
                    stations: isDigital ? 3 : OrderStage.way.length,
                    height: 112),
              ],
            ),
    );
  }

  /// What is read on a screen is ordered, confirmed and there.
  static int _reachedOnTheScreen(int reached) =>
      reached == OrderStage.way.length ? 3 : reached.clamp(1, 2);
}
