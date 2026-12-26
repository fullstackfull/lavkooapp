import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/widgets/refund_product_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class RefundProductBottomSheetWidget extends StatefulWidget {
  final String? title;
  final String? description;
  final String? orderID;

  const RefundProductBottomSheetWidget({
    super.key,
    required this.title,
    required this.description,
    this.orderID,
  });

  @override
  State<RefundProductBottomSheetWidget> createState() =>
      _RefundProductBottomSheetWidgetState();
}

class _RefundProductBottomSheetWidgetState
    extends State<RefundProductBottomSheetWidget> {
  @override
  Widget build(BuildContext context) {
    final orderDetailsController = context.watch<OrderDetailsController>();

    return LavkooSheet(
      title: getTranslated('refund_request', context),
      note: getTranslated('choose_the_item', context),
      rows: [
        for (var i = 0;
            i < (orderDetailsController.orderDetails?.length ?? 0);
            i++)
          RefundProductWidget(
            orderDetailsModel: orderDetailsController.orderDetails![i],
            fromTrack: false,
            callback: () {
              showCustomSnackBarWidget(
                getTranslated('review_submitted_successfully', context),
                context,
                snackBarType: SnackBarType.success,
              );
            },
            orderType: orderDetailsController.orders!.orderType!,
            paymentStatus: orderDetailsController.orders!.paymentStatus!,
            orderId:
                orderDetailsController.orderDetails!.first.orderId.toString(),
            index: i,
          ),
      ],
    );
  }
}
