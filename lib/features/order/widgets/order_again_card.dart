import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart'
    hide Product;
import 'package:syriapharmacy/features/reorder/controllers/re_order_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';

/// An order that came, offered once more: what was in it, what it cost then, and a button that puts it in the cart again.
class OrderAgainCard extends StatelessWidget {
  const OrderAgainCard(this.order, {super.key});

  final Orders order;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final things = order.details ?? const [];
    final again = context.watch<ReOrderController>();

    return LavkooPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(
                '${getTranslated('order', context)} ${numbered(context, order.id)}',
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
          ),
          LavkooStatus(getTranslated('delivered', context)!,
              tone: LavkooTone.good),
        ]),
        if (order.createdAt != null)
          Text(DateConverter.dateTimeStringToDateTime(order.createdAt!),
              style: textRegular.copyWith(
                  fontSize: 13, height: 1.7, color: palette.mutedText)),
        const SizedBox(height: 10),
        Row(children: [
          for (final thing in things.take(3))
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: InkWell(
                onTap: switch (thing.product?.thumbnailFullUrl?.path) {
                  final picture? when picture.isNotEmpty => () =>
                      ImageDialog.open(context, picture),
                  _ => null,
                },
                child: LavkooNiche(
                  width: 56,
                  height: 68,
                  child: CustomImageWidget(
                      image: thing.product?.thumbnailFullUrl?.path ?? ''),
                ),
              ),
            ),
          if (things.length > 3)
            Text('+${things.length - 3} ${getTranslated('more', context)}',
                style: textMedium.copyWith(
                    fontSize: 13.5, color: palette.mutedText)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(getTranslated('final_total', context) ?? '',
                  style: textRegular.copyWith(
                      fontSize: 13, color: palette.mutedText)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: LavkooMoney(
                    PriceConverter.convertOrderPrice(context, order.orderAmount,
                        market: order.market),
                    size: 24,
                    color: palette.text),
              ),
            ]),
          ),
          SizedBox(
            width: 150,
            child: CustomButton(
                isLoading: again.isLoading,
                buttonText: getTranslated('order_again', context),
                onTap: again.isLoading
                    ? null
                    : () => again.reorder(orderId: order.id.toString())),
          ),
        ]),
      ]),
    );
  }
}
