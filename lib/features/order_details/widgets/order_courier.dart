import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/cal_chat_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/delivery_man_review_dialog_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Who brings the order: called and written to while it is on its way, rated once it has arrived.
class OrderCourier extends StatelessWidget {
  const OrderCourier(this.orderProvider, {super.key});

  final OrderDetailsController orderProvider;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final order = orderProvider.orders!;
    final courier = order.deliveryMan!;
    final hasArrived = order.orderStatus == 'delivered';
    final since = DateTime.tryParse(order.deliverymanAssignedAt ?? '');
    final name = '${courier.fName} ${courier.lName}';
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.45, color: palette.mutedText);

    return LavkooPane(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          LavkooMedal(
            size: 66,
            child: LavkooPictureOrLetter(
                name: name, picture: courier.imageFullUrl?.path),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(getTranslated('delivery_man', context)!, style: quiet),
                Text(name,
                    style: tajawalHeavy.copyWith(
                        fontSize: 17, height: 1.35, color: palette.text)),
                if (since != null)
                  Text(
                      '${getTranslated('assign', context)!} '
                      '${DateConverter.estimatedDate(since.toLocal())}',
                      style: quiet),
              ],
            ),
          ),
          if (!hasArrived)
            CallAndChatWidget(orderProvider: orderProvider, orderModel: order),
        ]),
        if (hasArrived)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 16, end: 8),
            child: CustomButton(
              buttonText: getTranslated(
                  _review == null ? 'rate_the_courier' : 'update_review',
                  context),
              isBorder: true,
              onTap: () => _rate(context),
            ),
          ),
      ]),
    );
  }

  DeliveryManReview? get _review =>
      orderProvider.orderDetails?.firstOrNull?.order?.deliveryManReview;

  void _rate(BuildContext context) {
    final order = orderProvider.orders!;
    context.read<ReviewController>().removeData();
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => DeliveryManReviewDialogWidget(
              deliverymanAssignedAt: order.deliverymanAssignedAt,
              existingDeliveryManReview: _review,
              deliveryMan: order.deliveryMan!,
              orderId: order.id.toString(),
              callback: () => showCustomSnackBarWidget(
                  getTranslated('review_submitted_successfully', context)!,
                  context,
                  snackBarType: SnackBarType.success),
            ));
  }
}
