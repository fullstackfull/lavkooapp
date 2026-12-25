import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/order_country_name.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';

class OrderWidget extends StatefulWidget {
  final Orders? orderModel;
  const OrderWidget({super.key, this.orderModel});

  @override
  State<OrderWidget> createState() => _OrderWidgetState();
}

class _OrderWidgetState extends State<OrderWidget> {
  final tooltipController = JustTheController();

  @override
  Widget build(BuildContext context) {
    final String? countryName =
        OrderCountryName.of(context, widget.orderModel?.market);
    double orderAmount = 0;
    double tax = 0;

    if (widget.orderModel?.orderType == 'POS') {
      double itemsPrice = 0;
      double discount = 0;
      double? eeDiscount = 0;

      double coupon = 0;
      double shipping = 0;
      if (widget.orderModel?.details != null &&
          widget.orderModel!.details!.isNotEmpty) {
        coupon = widget.orderModel?.discountAmount ?? 0;
        shipping = widget.orderModel?.shippingCost ?? 0;
        tax = widget.orderModel?.totalTaxAmount ?? 0;

        for (var orderDetails in widget.orderModel!.details!) {
          itemsPrice = itemsPrice + (orderDetails.price! * orderDetails.qty!);
          discount = discount + orderDetails.discount!;
          // tax = tax + orderDetails.tax!;
        }
        if (widget.orderModel!.orderType == 'POS') {
          if (widget.orderModel!.extraDiscountType == 'percent') {
            eeDiscount = itemsPrice * (widget.orderModel!.extraDiscount! / 100);
          } else {
            eeDiscount = widget.orderModel!.extraDiscount;
          }
        }
      }
      double subTotal = itemsPrice + tax - discount;

      orderAmount = subTotal + shipping - coupon - eeDiscount!;
    }

    final look = LavkooLook.of(context);
    final palette = look.palette;
    final order = widget.orderModel!;
    final reached = OrderStage.reached(order.orderStatus);
    final note = (order.editDueAmount ?? 0) > 0
        ? 'you_will_pay_due_the_amount'
        : (order.editReturnAmount ?? 0) > 0
            ? 'admin_return_the_excess_amount_to_you'
            : null;

    return LavkooPanel(
      padding: EdgeInsets.zero,
      onTap: () => RouterHelper.getOrderDetailsScreenRoute(
        action: RouteAction.push,
        orderId: order.id!,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: look.innerCorners,
              child: ColoredBox(
                color: palette.surfaceAlt,
                child: CustomImageWidget(
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  placeholder: Images.placeholder,
                  image: order.sellerIs == 'admin'
                      ? context
                              .read<SplashController>()
                              .configModel
                              ?.inHouseShop
                              ?.imageFullUrl
                              ?.path ??
                          ''
                      : '${order.seller?.shop?.imageFullUrl?.path}',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text('${getTranslated('order', context)!} #${order.id}',
                          style: tajawalHeavy.copyWith(
                              fontSize: 16, color: palette.text)),
                      if (order.editedStatus == 1)
                        Text('(${getTranslated('edited', context)})',
                            style: textMedium.copyWith(
                                fontSize: 12, color: palette.mutedText)),
                      if (order.editedStatus == 1 && note != null)
                        JustTheTooltip(
                          backgroundColor: Colors.black87,
                          controller: tooltipController,
                          preferredDirection: AxisDirection.up,
                          tailLength: 10,
                          tailBaseWidth: 20,
                          content: Container(
                            width: 250,
                            padding: const EdgeInsets.all(
                                Dimensions.paddingSizeSmall),
                            child: Text(getTranslated(note, context)!,
                                style:
                                    titleRegular.copyWith(color: Colors.white)),
                          ),
                          child: InkResponse(
                            onTap: () => tooltipController.showTooltip(),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: CustomAssetImageWidget(
                                  (order.editDueAmount ?? 0) > 0
                                      ? Images.orderDueAmountIcon
                                      : Images.orderReturnAmountIcon,
                                  height: 18,
                                  width: 18),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(spacing: 10, children: [
                    Text(
                      DateConverter.dayOf(DateTime.parse(order.createdAt!)),
                      style: textRegular.copyWith(
                          fontSize: 13, color: palette.mutedText),
                    ),
                    if (countryName != null)
                      Text(countryName,
                          style: textMedium.copyWith(
                              fontSize: 13, color: palette.mutedText)),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: 8),
            LavkooStatus(
                getTranslated(order.orderStatus, context) ??
                    order.orderStatus ??
                    '',
                tone: OrderStage.tone(order.orderStatus)),
          ]),
        ),
        if (reached != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: ExcludeSemantics(
              child: Row(children: [
                for (var at = 0; at < OrderStage.way.length; at++) ...[
                  if (at > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: at < reached
                            ? (reached == OrderStage.way.length
                                ? palette.success
                                : palette.primary)
                            : palette.surfaceAlt,
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        Container(
          color: palette.surfaceAlt.withValues(alpha: .5),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
          child: Row(children: [
            Expanded(
              child: Text(countOfItems(context, order.orderDetailsCount ?? 0),
                  style: textMedium.copyWith(
                      fontSize: 13, color: palette.mutedText)),
            ),
            Text(
              PriceConverter.convertOrderPrice(
                context,
                order.orderType == 'POS' ? orderAmount : order.orderAmount,
                market: widget.orderModel!.market,
              ),
              style: tajawalHeavy.copyWith(fontSize: 17, color: palette.text),
            ),
            const SizedBox(width: 4),
            Icon(forwardChevron(context), size: 20, color: palette.mutedText),
          ]),
        ),
      ]),
    );
  }
}
