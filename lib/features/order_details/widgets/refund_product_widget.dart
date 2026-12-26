import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_request_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_details_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class RefundProductWidget extends StatefulWidget {
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  final String orderId;
  final String paymentStatus;
  final Function callback;
  final bool fromTrack;
  final int index;
  const RefundProductWidget(
      {super.key,
      required this.orderDetailsModel,
      required this.callback,
      required this.orderType,
      required this.paymentStatus,
      this.fromTrack = false,
      required this.orderId,
      required this.index});

  @override
  State<RefundProductWidget> createState() => _RefundProductWidgetState();
}

class _RefundProductWidgetState extends State<RefundProductWidget> {
  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 13, height: 1.6, color: palette.mutedText);
    final variant = widget.orderDetailsModel.variant ?? '';
    final hasDiscount = widget.orderDetailsModel.discount! > 0 &&
        (widget.orderDetailsModel.productDetails?.discount != null ||
            widget.orderDetailsModel.productDetails?.clearanceSale != null);

    return LavkooPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooAbout(
          onTap: () => RouterHelper.getProductDetailsRoute(
              action: RouteAction.push,
              productId: widget.orderDetailsModel.productDetails!.id!,
              slug: widget.orderDetailsModel.productDetails!.slug),
          picture:
              '${widget.orderDetailsModel.productDetails?.thumbnailFullUrl?.path}',
          name: widget.orderDetailsModel.productDetails?.name ?? '',
          facts: [
            Text(
                '${getTranslated('qty', context)}: ${widget.orderDetailsModel.qty}',
                style: quiet),
            if (variant.isNotEmpty)
              Text('${getTranslated('variations', context)}: $variant',
                  style: quiet),
            Text(
                PriceConverter.convertPrice(
                    context, widget.orderDetailsModel.price),
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
          ],
          trailing: hasDiscount
              ? LavkooStatus(
                  widget.orderDetailsModel.productDetails?.clearanceSale != null
                      ? PriceConverter.percentageCalculation(
                          context,
                          (widget.orderDetailsModel.price! *
                              widget.orderDetailsModel.qty!),
                          widget.orderDetailsModel.productDetails?.clearanceSale
                              ?.discountAmount,
                          widget.orderDetailsModel.productDetails?.clearanceSale
                              ?.discountType,
                        )
                      : PriceConverter.percentageCalculation(
                          context,
                          (widget.orderDetailsModel.price! *
                              widget.orderDetailsModel.qty!),
                          widget.orderDetailsModel.productDetails?.discount,
                          widget.orderDetailsModel.productDetails?.discountType,
                        ),
                  tone: LavkooTone.good)
              : null,
        ),
        _buildRefundButton(context,
            Provider.of<SplashController>(context, listen: false).configModel),
      ]),
    );
  }

  Widget _buildRefundButton(BuildContext context, ConfigModel? configModel) {
    final orderDetails = widget.orderDetailsModel;
    final orderType = widget.orderType;

    return Consumer2<OrderController, RefundController>(
        builder: (context, orderController, refundController, _) {
      final canRefund = _canRefundRequest(configModel);
      final showRefundStatusButton = orderController.orderTypeIndex == 1 &&
          orderDetails.refundReq != 0 &&
          orderType != "POS";
      if (!canRefund && !showRefundStatusButton) return const SizedBox();
      final isLoading = refundController.isRefund &&
          (orderDetails.id == refundController.getSelectedOrderDetailsId);

      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: CustomButton(
            isBorder: !canRefund,
            isLoading: isLoading,
            buttonText: getTranslated(
                canRefund ? 'req_refund' : 'view_refund', context),
            onTap: isLoading
                ? null
                : canRefund
                    ? () {
                        Provider.of<ReviewController>(context, listen: false)
                            .removeData();
                        refundController.removeRefundDetails();

                        refundController
                            .getRefundReqInfo(orderDetails.id)
                            .then((value) {
                          if (value.response?.statusCode == 200 &&
                              context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RefundRequestWidget(
                                  product: orderDetails.productDetails,
                                  orderDetailsId: orderDetails.id!,
                                  orderId: widget.orderId,
                                ),
                              ),
                            );
                          }
                        });
                      }
                    : () {
                        Provider.of<ReviewController>(context, listen: false)
                            .removeData();
                        Provider.of<RefundController>(context, listen: false)
                            .removeRefundDetails();
                        refundController
                            .getRefundReqInfo(orderDetails.id)
                            .then((value) {
                          if (value.response?.statusCode == 200 &&
                              context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RefundDetailsWidget(
                                  product: orderDetails.productDetails,
                                  orderDetailsId: orderDetails.id,
                                  orderDetailsModel: orderDetails,
                                  createdAt: orderDetails.createdAt,
                                ),
                              ),
                            );
                          }
                        });
                      }),
      );
    });
  }

  bool _canRefundRequest(ConfigModel? configModel) =>
      widget.orderDetailsModel.order?.status == 'delivered' &&
      widget.orderDetailsModel.refundReq == 0 &&
      widget.orderType != "POS" &&
      widget.orderDetailsModel.refundStartedAt != null &&
      DateTime.parse(widget.orderDetailsModel.refundStartedAt!)
              .difference(DateTime.now())
              .inDays
              .abs() <=
          (configModel?.refundDayLimit ?? 0) &&
      (configModel?.refundDayLimit != 0);
}
