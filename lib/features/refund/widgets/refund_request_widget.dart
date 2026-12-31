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
import 'package:syriapharmacy/features/refund/domain/models/return_form.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_image_selection_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_thing.dart';
import 'package:syriapharmacy/features/refund/widgets/return_choices.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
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
  ReturnChoice _choice = const ReturnChoice();

  @override
  void dispose() {
    _refundReasonController.dispose();
    super.dispose();
  }

  void _send(RefundController refunds) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final form = refunds.refundInfoModel?.form ?? const ReturnForm();
    if (form.reasons.isNotEmpty && _choice.reason == null) {
      showCustomSnackBarWidget(
          getTranslated('choose_why_it_goes_back', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    refunds.refundRequest(
        '${widget.line.orderId}',
        widget.line.id!,
        _comesBack(form) ?? refunds.refundInfoModel?.refund?.refundAmount ?? 0,
        _refundReasonController.text.trim(),
        choice: _choice);
  }

  /// For the pieces that were chosen, in the shop's own sum.
  double? _comesBack(ReturnForm form) {
    final pieces = _choice.pieces ?? form.piecesLeft ?? 0;
    return pieces > 0 && pieces <= form.worth.length
        ? form.worth[pieces - 1]
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final refunds = context.watch<RefundController>();
    final refund = refunds.refundInfoModel?.refund;
    final form = refunds.refundInfoModel?.form ?? const ReturnForm();
    final isSplit = (_choice.pieces ?? form.piecesLeft ?? widget.line.qty) !=
        widget.line.qty;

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
          ReturnChoices(
              form: form,
              choice: _choice,
              onChange: (choice) => setState(() => _choice = choice)),
          if (refund != null && !isSplit)
            _counted(context, refund)
          else if (_comesBack(form) case final sum?)
            _ofThePieces(context, sum),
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
                      form.reasons.isEmpty ? written?.trim() : 'told',
                      'reason_required')),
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

  Widget _ofThePieces(BuildContext context, double sum) => LavkooReceipt(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 26),
        write: (amount) => PriceConverter.convertOrderPrice(context, amount,
            market: widget.line.order?.market),
        sums: const [],
        total: LavkooSum(getTranslated('total_refund_amount', context)!, sum),
      );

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
