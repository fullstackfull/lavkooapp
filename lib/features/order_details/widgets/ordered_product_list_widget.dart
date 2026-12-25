import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class OrderProductListWidget extends StatelessWidget {
  final String? orderType;
  final String? orderId;
  final bool fromTrack;
  final int? isGuest;
  const OrderProductListWidget(
      {super.key,
      this.orderType,
      this.fromTrack = false,
      this.isGuest,
      this.orderId});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderDetailsController>();

    return Column(children: [
      for (final (index, line) in (orders.orderDetails ?? []).indexed) ...[
        if (index > 0)
          Divider(
              height: 1,
              thickness: .8,
              indent: 16,
              endIndent: 16,
              color: LavkooLook.of(context).palette.border),
        OrderDetailsWidget(
            orderDetailsModel: line,
            isGuest: isGuest,
            fromTrack: fromTrack,
            callback: () => showCustomSnackBarWidget(
                getTranslated('review_submitted_successfully', context),
                context,
                snackBarType: SnackBarType.success),
            orderType: orderType!,
            paymentStatus: orders.orders!.paymentStatus!,
            orderId: orderId!,
            index: index),
      ],
    ]);
  }
}
