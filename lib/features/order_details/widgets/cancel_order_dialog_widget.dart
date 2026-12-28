import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

/// Asked before an order is cancelled; the answer goes to the shop, and the sheet stays until the shop has said yes.
class CancelOrderDialogWidget extends StatelessWidget {
  const CancelOrderDialogWidget({super.key, required this.orderId});

  final int? orderId;

  @override
  Widget build(BuildContext context) {
    final orderController = context.watch<OrderController>();

    return LavkooConfirm(
      scene: LavkooScene.ringsApart,
      title:
          getTranslated('are_you_sure_you_want_to_cancel_your_order', context)!,
      cancel: getTranslated('keep_the_order', context),
      confirm: getTranslated('cancel_order', context)!,
      isDanger: true,
      isWorking: orderController.isLoading,
      onConfirm: () {
        if (!orderController.isLoading) {
          orderController.cancelOrder(context, orderId).then((value) {
            if (value.response?.statusCode == 200) {
              orderController.getOrderList(1, orderController.selectedType);
              if (context.mounted) {
                Navigator.pop(context);
                Navigator.pop(context);
                showCustomSnackBarWidget(
                    getTranslated('order_cancelled_successfully', context)!,
                    context,
                    snackBarType: SnackBarType.success);
              }
            }
          });
        }
      },
    );
  }
}
