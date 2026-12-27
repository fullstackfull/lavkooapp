import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/review_button_widget.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class OrderDetailsWidget extends StatefulWidget {
  final OrderDetailsModel orderDetailsModel;
  final String orderType;
  final String orderId;
  final String paymentStatus;
  final Function callback;
  final bool fromTrack;
  final int? isGuest;
  final int index;
  const OrderDetailsWidget(
      {super.key,
      required this.orderDetailsModel,
      required this.callback,
      required this.orderType,
      required this.paymentStatus,
      this.fromTrack = false,
      this.isGuest,
      required this.orderId,
      required this.index});

  @override
  State<OrderDetailsWidget> createState() => _OrderDetailsWidgetState();
}

class _OrderDetailsWidgetState extends State<OrderDetailsWidget> {
  DigitalVariation? digitalVariation;

  String? downloadMessage;
  File? downloadedFile;

  @override
  Widget build(BuildContext context) {
    if (widget.orderDetailsModel.productDetails != null &&
        widget.orderDetailsModel.variant != null &&
        widget.orderDetailsModel.variant!.isNotEmpty &&
        widget.orderDetailsModel.productDetails?.productType == 'digital') {
      for (DigitalVariation dv
          in widget.orderDetailsModel.productDetails!.digitalVariation ?? []) {
        if (dv.variantKey == widget.orderDetailsModel.variant) {
          digitalVariation = dv;
        }
      }
    }

    final look = LavkooLook.of(context);
    final palette = look.palette;
    final line = widget.orderDetailsModel;
    final product = line.productDetails;
    final isDigitalAndPaid =
        product?.productType == 'digital' && widget.paymentStatus == 'paid';
    final isReviewed =
        line.order?.status == 'delivered' && widget.orderType != "POS";

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: product == null
              ? null
              : () => RouterHelper.getProductDetailsRoute(
                  action: RouteAction.push,
                  productId: product.id!,
                  slug: product.slug),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              ClipRRect(
                borderRadius: look.innerCorners,
                child: ColoredBox(
                  color: palette.surfaceAlt,
                  child: CustomImageWidget(
                      image: '${product?.thumbnailFullUrl?.path}',
                      width: 84,
                      height: 84,
                      fit: BoxFit.contain),
                ),
              ),
              if (line.discount! > 0 &&
                  (product?.discount != null || product?.clearanceSale != null))
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadiusDirectional.only(
                            topStart: look.innerCorners.topLeft,
                            bottomEnd: look.innerCorners.topLeft / 2)),
                    child: CustomDirectionalityWidget(
                      child: Text(
                          product?.clearanceSale != null
                              ? PriceConverter.percentageCalculation(
                                  context,
                                  line.price! * line.qty!,
                                  product?.clearanceSale?.discountAmount,
                                  product?.clearanceSale?.discountType)
                              : PriceConverter.percentageCalculation(
                                  context,
                                  line.price! * line.qty!,
                                  product?.discount,
                                  product?.discountType),
                          style: textBold.copyWith(
                              fontSize: 11, color: palette.onAccent)),
                    ),
                  ),
                ),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product?.name ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textBold.copyWith(
                          fontSize: 14, height: 1.45, color: palette.text)),
                  if (line.variant case final variant?
                      when variant.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('${getTranslated('variations', context)}: $variant',
                        style: textRegular.copyWith(
                            fontSize: 13, color: palette.mutedText)),
                  ],
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Text(
                          PriceConverter.convertOrderPrice(context, line.price,
                              market: widget.orderDetailsModel.order?.market),
                          style: tajawalHeavy.copyWith(
                              fontSize: 15, color: palette.text)),
                    ),
                    Text('${getTranslated('qty', context)}: ${line.qty}',
                        style: textMedium.copyWith(
                            fontSize: 13, color: palette.mutedText)),
                  ]),
                ],
              ),
            ),
          ]),
        ),
        if (isDigitalAndPaid) ...[
          const SizedBox(height: 12),
          Consumer<OrderDetailsController>(
            builder: (context, orderProvider, _) => CustomButton(
              buttonText: getTranslated('download', context),
              isLoading: orderProvider.isDownloaodLoading &&
                  orderProvider.downloaodIndex == widget.index,
              onTap: () {
                if (product!.digitalProductType == 'ready_after_sell' &&
                    line.digitalFileAfterSell == null) {
                  showCustomSnackBarWidget(
                      getTranslated('product_not_uploaded_yet', context),
                      context,
                      snackBarType: SnackBarType.success);
                } else if (context.read<AuthController>().isLoggedIn() &&
                    widget.isGuest == 0) {
                  _downloadProduct();
                } else {
                  _askForTheCode(orderProvider);
                }
              },
            ),
          ),
        ],
        if (isReviewed) ...[
          const SizedBox(height: 12),
          ReviewButtonWidget(
              orderDetailsModel: line,
              orderId: widget.orderId,
              orderType: widget.orderType,
              callback: widget.callback,
              index: widget.index),
        ],
      ]),
    );
  }

  bool isRefundDetailButtonPressed(RefundController refundController) {
    return refundController.isRefund &&
        (widget.orderDetailsModel.id ==
            refundController.getSelectedOrderDetailsId);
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

  /// Who is not signed in proves with a code that the order is theirs, and the file follows it.
  Future<void> _askForTheCode(OrderDetailsController orders) async {
    final int line = widget.orderDetailsModel.id!;
    final answer = await orders.downloadDigitalProduct(orderDetailsId: line);
    if (!mounted ||
        answer.response?.statusCode != 200 ||
        OrderDetailsController.secondsOfACode(answer.response!.data) == null) {
      return;
    }
    RouterHelper.getVerificationRoute(
        action: RouteAction.push,
        fromPage: FromPage.digitalProduct,
        fromDigitalProduct: true,
        orderId: line,
        userInput: widget.orderDetailsModel.order?.phone ??
            orders.orders?.shippingAddressData?.phone ??
            orders.orders?.billingAddressData?.phone ??
            '');
  }

  void _downloadProduct() {
    String url = widget.orderDetailsModel.productDetails!.digitalProductType ==
            'ready_after_sell'
        ? '${widget.orderDetailsModel.digitalFileAfterSellFullUrl?.path}'
        : '${widget.orderDetailsModel.productDetails?.digitalFileReadyFullUrl?.path}';

    String filename = widget
                .orderDetailsModel.productDetails!.digitalProductType ==
            'ready_after_sell'
        ? '${widget.orderDetailsModel.digitalFileAfterSellFullUrl?.key}'
        : '${widget.orderDetailsModel.productDetails?.digitalFileReadyFullUrl?.key}';

    Provider.of<OrderDetailsController>(context, listen: false)
        .productDownload(url: url, fileName: filename, index: widget.index);
  }
}
