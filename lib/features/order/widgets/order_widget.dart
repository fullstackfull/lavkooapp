import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/order/domain/models/order_amount.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order/widgets/order_shelf.dart';
import 'package:syriapharmacy/features/storefront/widgets/market_flag.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One order of the list: what is in it stands on a shelf, and under the shelf is written what it is.
class OrderWidget extends StatelessWidget {
  final Orders? orderModel;
  const OrderWidget({super.key, this.orderModel});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final order = orderModel!;

    return LavkooPress(
      onTap: () => RouterHelper.getOrderDetailsScreenRoute(
          action: RouteAction.push, orderId: order.id!),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          OrderShelf(
              photos: order.photos, end: OrderStateMark(order.orderStatus)),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: OrderName(order)),
            const SizedBox(width: 12),
            LavkooMoney(
                PriceConverter.convertOrderPrice(context, order.amountToShow,
                    market: order.market),
                size: 21,
                color: palette.text),
          ]),
        ]),
      ),
    );
  }
}

/// What an order is called by: its number, its day, how much is in it, where it was sold, and what became of its sum
/// when the shop changed it.
class OrderName extends StatelessWidget {
  const OrderName(this.order, {super.key});

  final Orders order;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);
    final isEdited = order.editedStatus == 1;
    final change = (order.editDueAmount ?? 0) > 0
        ? 'you_will_pay_due_the_amount'
        : (order.editReturnAmount ?? 0) > 0
            ? 'admin_return_the_excess_amount_to_you'
            : null;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
              '${getTranslated('order', context)!} ${numbered(context, order.id)}',
              style: tajawalHeavy.copyWith(
                  fontSize: 16, height: 1.5, color: palette.text)),
          if (isEdited)
            Text('(${getTranslated('edited', context)})', style: quiet),
        ],
      ),
      Wrap(spacing: 14, children: [
        Text(DateConverter.dayOf(DateTime.parse(order.createdAt!)),
            style: quiet),
        if ((order.orderDetailsCount ?? 0) > 0)
          Text(countOfPieces(context, order.orderDetailsCount!), style: quiet),
        MarketOfOrder(order.market, style: quiet),
      ]),
      if (isEdited && change != null)
        Text(getTranslated(change, context)!,
            style: textMedium.copyWith(
                fontSize: 14, height: 1.5, color: palette.warning)),
    ]);
  }
}
