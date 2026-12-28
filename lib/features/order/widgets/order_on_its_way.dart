import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/order/domain/models/order_amount.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order/widgets/order_road.dart';
import 'package:syriapharmacy/features/order/widgets/order_shelf.dart';
import 'package:syriapharmacy/features/order/widgets/order_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The order that is nearest to the customer's door, on its road through the garden.
class OrderOnItsWay extends StatelessWidget {
  const OrderOnItsWay(this.order, {super.key});

  final Orders order;

  /// Of those that are under way the one that has come farthest, and the newest of these; null where none is on the road.
  static Orders? of(Iterable<Orders> orders) {
    Orders? nearest;
    for (final order in orders) {
      final reached = OrderStage.reached(order.orderStatus);
      if (reached == null || reached == OrderStage.way.length) continue;
      if (nearest == null ||
          reached > OrderStage.reached(nearest.orderStatus)!) {
        nearest = order;
      }
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      onTap: () => RouterHelper.getOrderDetailsScreenRoute(
          action: RouteAction.push, orderId: order.id!),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(OrderStage.wordOf(context, order.orderStatus),
                    style: tajawalBlack.copyWith(
                        fontSize: 27,
                        height: 1.25,
                        color: night.garden.sandBright)),
                const SizedBox(height: 4),
                OrderName(order),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OrderThings(order.photos),
        ]),
        const SizedBox(height: 6),
        OrderRoad(reached: OrderStage.reached(order.orderStatus)!),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: LavkooMoney(
                  PriceConverter.convertOrderPrice(context, order.amountToShow,
                      market: order.market),
                  size: 27,
                  color: night.palette.text),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 156,
            child: CustomButton(
              buttonText: getTranslated('track_order', context),
              onTap: () => RouterHelper.getTrackingResultRoute(
                  action: RouteAction.push, orderID: '${order.id}'),
            ),
          ),
        ]),
      ]),
    );
  }
}
