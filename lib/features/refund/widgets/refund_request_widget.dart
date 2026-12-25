import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_image_selection_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

import '../../product/domain/models/product_model.dart';

class RefundRequestWidget extends StatefulWidget {
  final Product? product;
  final int orderDetailsId;
  final String orderId;
  const RefundRequestWidget(
      {super.key,
      this.product,
      required this.orderDetailsId,
      required this.orderId});

  @override
  State<RefundRequestWidget> createState() => _RefundRequestWidgetState();
}

class _RefundRequestWidgetState extends State<RefundRequestWidget> {
  final TextEditingController _refundReasonController = TextEditingController();

  @override
  void dispose() {
    super.dispose();

    _refundReasonController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final refundController = context.watch<RefundController>();

    return LavkooPage(
      title: getTranslated('refund_request', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: refundController.isLoading,
            buttonText: getTranslated('send_request', context),
            onTap: () {
              String reason = _refundReasonController.text.trim().toString();
              if (reason.isEmpty) {
                showCustomSnackBarWidget(
                    getTranslated('reason_required', context) ?? '', context,
                    snackBarType: SnackBarType.warning);
              } else {
                refundController.refundRequest(
                    widget.orderId,
                    widget.orderDetailsId,
                    refundController.refundInfoModel!.refund!.refundAmount,
                    reason);
              }
            }),
      ),
      slivers: [
        SliverList.list(children: [
          if (refundController.refundInfoModel?.refund != null)
            LavkooPanel(
              child: Column(children: [
                TitleWithAmountRow(
                    title: getTranslated('total_price', context)!,
                    amount: PriceConverter.convertPrice(
                        context,
                        refundController
                                .refundInfoModel!.refund!.productPrice! *
                            refundController
                                .refundInfoModel!.refund!.quntity!)),
                TitleWithAmountRow(
                    title: getTranslated('product_discount', context)!,
                    amount:
                        '-${PriceConverter.convertPrice(context, refundController.refundInfoModel!.refund!.productTotalDiscount)}'),
                TitleWithAmountRow(
                    title: getTranslated('tax', context)!,
                    amount: PriceConverter.convertPrice(
                        context,
                        refundController
                            .refundInfoModel!.refund!.productTotalTax)),
                TitleWithAmountRow(
                    title: getTranslated('sub_total', context)!,
                    amount: PriceConverter.convertPrice(context,
                        refundController.refundInfoModel!.refund!.subtotal)),
                TitleWithAmountRow(
                    title: getTranslated('coupon_discount', context)!,
                    amount: PriceConverter.convertPrice(
                        context,
                        refundController
                            .refundInfoModel!.refund!.couponDiscount)),
                if ((refundController
                            .refundInfoModel?.refund?.referralDiscount ??
                        0) >
                    0)
                  TitleWithAmountRow(
                    title: getTranslated('referral_discount', context)!,
                    amount:
                        '-${PriceConverter.convertPrice(context, refundController.refundInfoModel!.refund!.referralDiscount)}',
                  ),
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: palette.border, height: 1)),
                Row(children: [
                  Expanded(
                    child: Text(getTranslated('total_refund_amount', context)!,
                        style: textBold.copyWith(
                            fontSize: 15, color: palette.text)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                      PriceConverter.convertPrice(
                          context,
                          refundController
                              .refundInfoModel!.refund!.refundAmount),
                      style: tajawalHeavy.copyWith(
                          fontSize: 19, color: palette.text)),
                ]),
              ]),
            ),
          LavkooPanel(
            title: getTranslated('refund_reason', context),
            icon: Icons.edit_note_rounded,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextFieldWidget(
                      maxLines: 4,
                      controller: _refundReasonController,
                      inputAction: TextInputAction.done),
                  const SizedBox(height: 14),
                  const RefundImageSelectionWidget(),
                  const SizedBox(height: 8),
                  const MediaGuidanceWidget(of: 'refund_photo'),
                ]),
          ),
        ]),
      ],
    );
  }
}

class TitleWithAmountRow extends StatelessWidget {
  final String title;
  final String amount;
  const TitleWithAmountRow({
    super.key,
    required this.title,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) => LavkooFact(title, amount);
}
