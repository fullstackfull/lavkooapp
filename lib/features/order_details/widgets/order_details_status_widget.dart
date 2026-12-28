import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/refund_product_bottomsheet.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

/// What can be asked of an order beside following it: its invoice, and its money back.
class OrderDetailsMenu extends StatelessWidget {
  const OrderDetailsMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderDetailsController>();
    final order = orderProvider.orders;
    if (order == null || orderProvider.orderDetails == null) {
      return const SizedBox.shrink();
    }
    if (orderProvider.isInvoiceLoading) {
      return const SizedBox.square(
          dimension: 48, child: Center(child: LavkooRings(width: 30)));
    }

    void download() =>
        orderProvider.getOrderInvoice(order.id.toString(), context);

    final onlyInvoice = order.orderStatus != 'delivered' ||
        order.orderType == 'POS' ||
        showRefundRequest(
            context.read<SplashController>().configModel, orderProvider);
    if (onlyInvoice) {
      return LavkooRoundButton(
        icon: Icons.download_rounded,
        label: getTranslated('download_invoice_title', context)!,
        onTap: download,
      );
    }

    return LavkooRoundButton(
      icon: Icons.more_horiz_rounded,
      label: MaterialLocalizations.of(context).showMenuTooltip,
      onTap: () => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (sheet) => _WhatCanBeAsked(
            orderNumber: '#${order.id}',
            onInvoice: download,
            onRefund: showBottomSheet),
      ),
    );
  }

  bool showRefundRequest(ConfigModel? configModel,
          OrderDetailsController orderDetailsController) =>
      orderDetailsController.orderDetails?.first.order?.status == 'delivered' &&
      configModel?.refundDayLimit == 0 &&
      !refundRequested(orderDetailsController.orderDetails);

  bool refundRequested(List<OrderDetailsModel>? orderDetails) {
    if (orderDetails == null) return false;

    for (OrderDetailsModel order in orderDetails) {
      if (order.refundReq == 1) {
        return true;
      }
    }
    return false;
  }
}

class _WhatCanBeAsked extends StatelessWidget {
  const _WhatCanBeAsked(
      {required this.orderNumber,
      required this.onInvoice,
      required this.onRefund});

  final String orderNumber;
  final VoidCallback onInvoice;
  final VoidCallback onRefund;

  @override
  Widget build(BuildContext context) {
    void leaveFor(VoidCallback act) {
      Navigator.of(context).pop();
      act();
    }

    return LavkooSheet(
      title: '${getTranslated('order', context)} \u2066$orderNumber\u2069',
      child: LavkooRows(margin: EdgeInsets.zero, children: [
        LavkooRow(
          icon: Icons.download_rounded,
          title: getTranslated('download_invoice_title', context)!,
          onTap: () => leaveFor(onInvoice),
        ),
        LavkooRow(
          icon: Icons.assignment_return_outlined,
          title: getTranslated('refund_request', context)!,
          onTap: () => leaveFor(onRefund),
        ),
      ]),
    );
  }
}

void showBottomSheet() {
  showModalBottomSheet(
    context: Get.context!,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return const RefundProductBottomSheetWidget();
    },
  );
}
