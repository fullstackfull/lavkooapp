import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/offline_payment_section_widget.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/payment_method_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How an order was paid, at the foot of its receipt; and how what was added or taken off it afterwards was.
class OrderPaymentFacts extends StatelessWidget {
  const OrderPaymentFacts(this.orderProvider, {super.key});

  final OrderDetailsController orderProvider;

  @override
  Widget build(BuildContext context) {
    final order = orderProvider.orders!;
    final first = orderProvider.orderDetails?.firstOrNull;
    final edit = first?.latestEditHistory;
    final hasEdit = edit != null &&
        !(order.paymentStatus == 'unpaid' &&
            order.paymentMethod == 'cash_on_delivery');

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(
          padding: EdgeInsets.symmetric(vertical: 10), child: LavkooDots()),
      _heading(context, 'payment_info'),
      ..._status(context, 'payment_status_title', order.paymentStatus),
      LavkooFact(getTranslated('payment_method', context) ?? '',
          paymentMethodWords(context, order.paymentMethod!)),
      if (first?.order?.offlinePayments != null)
        OfflinePaymentSection(orderProvider: orderProvider),
      if (hasEdit) ...[
        const SizedBox(height: 14),
        _heading(context, 'another_payment_info'),
        if ((edit.orderDueAmount ?? 0) > 0)
          ..._status(context, 'payment_status', edit.orderDuePaymentStatus),
        if ((edit.orderReturnAmount ?? 0) > 0)
          ..._status(context, 'payment_status', edit.orderReturnPaymentStatus),
        for (final method in [
          edit.orderDuePaymentMethod,
          edit.orderReturnPaymentMethod
        ])
          if (method != null)
            LavkooFact(getTranslated('payment_method', context) ?? '',
                paymentMethodWords(context, method)),
        if (edit.orderDuePaymentInfo != null)
          CustomerPaymentSection(orderProvider: orderProvider),
      ],
    ]);
  }

  Widget _heading(BuildContext context, String key) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(getTranslated(key, context) ?? '',
            style: textBold.copyWith(
                fontSize: 15, color: LavkooLook.of(context).palette.text)),
      );

  List<Widget> _status(BuildContext context, String name, String? status) {
    if (status == null || status.isEmpty) return const [];
    final isSettled = status == 'paid' || status == 'returned';

    return [
      LavkooFact(
        getTranslated(name, context) ?? '',
        '',
        child: LavkooStatus(getTranslated(status, context) ?? status,
            tone: isSettled ? LavkooTone.good : LavkooTone.waiting),
      ),
    ];
  }
}
