import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_info_model.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_image_selection_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_thing.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Asks for the money of one bought thing back: the thing, what comes back for it and how that is counted, and why.
class RefundRequestWidget extends StatefulWidget {
  final OrderDetailsModel line;
  const RefundRequestWidget({super.key, required this.line});

  @override
  State<RefundRequestWidget> createState() => _RefundRequestWidgetState();
}

class _RefundRequestWidgetState extends State<RefundRequestWidget> {
  final _refundReasonController = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _refundReasonController.dispose();
    super.dispose();
  }

  void _send(RefundController refunds) {
    if (!(_form.currentState?.validate() ?? false)) return;
    refunds.refundRequest(
        '${widget.line.orderId}',
        widget.line.id!,
        refunds.refundInfoModel?.refund?.refundAmount,
        _refundReasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final refunds = context.watch<RefundController>();
    final refund = refunds.refundInfoModel?.refund;

    return LavkooPage(
      title: getTranslated('refund_request', context)!,
      keepsKeyboardOver: true,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: refunds.isLoading,
            buttonText: getTranslated('send_request', context),
            onTap: () => _send(refunds)),
      ),
      slivers: [
        SliverList.list(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
            child: RefundedThing(widget.line, width: 88),
          ),
          if (refund != null) _counted(context, refund),
          LavkooHeading(
              getTranslated('request_reason_refund_details', context)!),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Form(
              key: _form,
              child: CustomTextFieldWidget(
                  maxLines: 4,
                  controller: _refundReasonController,
                  inputType: TextInputType.multiline,
                  inputAction: TextInputAction.newline,
                  hintText: getTranslated('write_why_it_goes_back', context),
                  validator: (written) => ValidateCheck.validateEmptyText(
                      written?.trim(), 'reason_required')),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: RefundImageSelectionWidget(),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: MediaGuidanceWidget(of: 'refund_photo'),
          ),
        ]),
      ],
    );
  }

  Widget _counted(BuildContext context, Refund refund) => LavkooReceipt(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 26),
        write: (amount) => PriceConverter.convertOrderPrice(context, amount,
            market: widget.line.order?.market),
        sums: [
          LavkooSum(getTranslated('total_price', context)!,
              refund.productPrice! * refund.quntity!),
          for (final (name, amount, isLess) in [
            ('product_discount', refund.productTotalDiscount, true),
            ('tax', refund.productTotalTax, false),
            ('coupon_discount', refund.couponDiscount, true),
            ('referral_discount', refund.referralDiscount, true),
          ])
            if ((amount ?? 0) > 0)
              LavkooSum(getTranslated(name, context)!, amount!,
                  isLess: isLess, isSaved: false),
        ],
        total: LavkooSum(getTranslated('total_refund_amount', context)!,
            refund.refundAmount!),
      );
}
