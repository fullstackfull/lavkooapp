import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/review_button_widget.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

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

    final line = widget.orderDetailsModel;
    final product = line.productDetails;
    final isDigitalAndPaid =
        product?.productType == 'digital' && widget.paymentStatus == 'paid';
    final isReviewed =
        line.order?.status == 'delivered' && widget.orderType != "POS";

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _BoughtThing(line, tag: _photoTag),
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
                      snackBarType: SnackBarType.warning);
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
        if (isReviewed)
          ReviewButtonWidget(
              orderDetailsModel: line,
              orderId: widget.orderId,
              orderType: widget.orderType,
              callback: widget.callback,
              index: widget.index),
      ]),
    );
  }

  String get _photoTag => 'order-line-${widget.orderDetailsModel.id}';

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

/// What was bought, as it stands on the shelf of the order: it leads to its page, and its photograph goes along.
class _BoughtThing extends StatelessWidget {
  const _BoughtThing(this.line, {required this.tag});

  final OrderDetailsModel line;
  final String tag;

  static const double _width = 78;
  static const double _height = 94;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);
    final product = line.productDetails;
    final variant = line.variant ?? '';
    final off = line.discount ?? 0;
    String written(double? amount) =>
        PriceConverter.convertOrderPrice(context, amount,
            market: line.order?.market);

    return LavkooPress(
      onTap: product == null
          ? null
          : () => RouterHelper.getProductDetailsRoute(
              action: RouteAction.push,
              productId: product.id!,
              slug: product.slug,
              heroTag: tag,
              image: product.thumbnailFullUrl?.path),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SharedPhoto(
          tag: tag,
          child: LavkooNiche(
            width: _width,
            height: _height,
            child: CustomImageWidget(
                image: '${product?.thumbnailFullUrl?.path}',
                width: _height,
                height: _height),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LavkooName(line.nameToRead,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.4, color: palette.text)),
            if (variant.isNotEmpty)
              Text(
                  '${getTranslated('variations', context)}: \u2068$variant\u2069',
                  style: quiet),
            Text('${getTranslated('qty', context)}: ${line.qty}', style: quiet),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LavkooMoney(written(line.price), size: 19, color: palette.text),
                if (off > 0)
                  LavkooSaving(
                      '${getTranslated('discount', context)} ${inOnePiece(written(off))}'),
              ],
            ),
          ]),
        ),
      ]),
    );
  }
}
