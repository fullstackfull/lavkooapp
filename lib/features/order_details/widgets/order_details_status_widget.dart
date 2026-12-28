import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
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
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheet) => _WhatCanBeAsked(
            orderNumber: numbered(context, order.id),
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

/// Two things that can be had of a delivered order, each with the object it is about: its paper, and the parcel that goes back.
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
      title: '${getTranslated('order', context)} $orderNumber',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _Asked(
                scene: LavkooScene.receipt,
                title: getTranslated('download_invoice_title', context)!,
                note: getTranslated('invoice_as_a_file', context)!,
                onTap: () => leaveFor(onInvoice),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Asked(
                scene: LavkooScene.parcel,
                title: getTranslated('refund_request', context)!,
                note: getTranslated('refund_for_a_product', context)!,
                onTap: () => leaveFor(onRefund),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Asked extends StatelessWidget {
  const _Asked({
    required this.scene,
    required this.title,
    required this.note,
    required this.onTap,
  });

  final LavkooScene scene;
  final String title;
  final String note;
  final VoidCallback onTap;

  static const double _object = 104;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPane(
      kind: PaneKind.inset,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      onTap: onTap,
      child: Column(children: [
        LavkooStill(scene, size: _object, hasHalo: true),
        const SizedBox(height: 10),
        Text(title,
            textAlign: TextAlign.center,
            style: tajawalHeavy.copyWith(
                fontSize: 16, height: 1.35, color: palette.text)),
        const SizedBox(height: 4),
        LavkooEvenLines(Text(note,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.5, color: palette.mutedText))),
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
