import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/refund_product_bottomsheet.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

/// What can be asked of an order beside following it: its invoice, and its money back.
class OrderDetailsMenu extends StatelessWidget {
  const OrderDetailsMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderDetailsController>();
    final order = orderProvider.orders;
    final palette = LavkooLook.of(context).palette;
    if (order == null || orderProvider.orderDetails == null) {
      return const SizedBox.shrink();
    }
    if (orderProvider.isInvoiceLoading) {
      return SizedBox.square(
        dimension: 48,
        child: Center(
          child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: palette.primary)),
        ),
      );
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

    PopupMenuItem<VoidCallback> item(
            String text, IconData icon, VoidCallback action) =>
        PopupMenuItem(
          value: action,
          height: 52,
          child: Row(children: [
            Icon(icon, size: 20, color: palette.primary),
            const SizedBox(width: 12),
            Text(getTranslated(text, context)!,
                style: textMedium.copyWith(fontSize: 14, color: palette.text)),
          ]),
        );

    return PopupMenuButton<VoidCallback>(
      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: LavkooLook.of(context).innerCorners),
      offset: const Offset(0, 48),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        item('download_invoice_title', Icons.download_rounded, download),
        item('refund_request', Icons.assignment_return_outlined,
            showBottomSheet),
      ],
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: palette.surface,
                shape: BoxShape.circle,
                border: LavkooLook.of(context).hairline),
            child: Icon(Icons.more_vert_rounded, size: 20, color: palette.text),
          ),
        ),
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

void showBottomSheet() {
  showModalBottomSheet(
    context: Get.context!,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: RefundProductBottomSheetWidget(
          title: '',
          description: '',
          orderID: '',
        ),
      );
    },
  );
}
