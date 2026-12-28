import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/transfer_slip.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Paying outside the app: which account, the slip that says how much goes where, and what the customer writes of the transfer they made.
class OfflinePaymentForm extends StatelessWidget {
  const OfflinePaymentForm({
    super.key,
    required this.amount,
    required this.chosen,
    required this.onChoose,
    required this.formKey,
    required this.note,
  });

  /// The amount as the customer reads it.
  final String amount;
  final int chosen;
  final ValueChanged<int> onChoose;
  final GlobalKey<FormState> formKey;
  final TextEditingController note;

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutController>();
    final methods = checkout.offlinePaymentModel?.offlineMethods ?? const [];
    if (methods.isEmpty) return const SizedBox.shrink();
    final method = methods[chosen];

    return Column(children: [
      if (methods.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Row(children: [
            for (final (index, one) in methods.indexed)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: LavkooChip(one.methodName ?? '',
                    isOn: index == chosen, onTap: () => onChoose(index)),
              ),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TransferSlip(amount: amount, method: method),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 34, 16, 0),
        child: Form(
          key: formKey,
          child: LavkooFieldGroup(
            getTranslated('about_your_transfer', context)!,
            note: getTranslated('offline_payment_helper_text', context),
            children: [
              for (final (index, field)
                  in (method.methodInformations ?? const []).indexed)
                _asked(checkout.inputFieldControllerList[index], field),
              CustomTextFieldWidget(
                  controller: note,
                  maxLines: 2,
                  labelText: getTranslated('note', context)),
            ],
          ),
        ),
      ),
    ]);
  }

  Widget _asked(TextEditingController written, MethodInformations field) {
    final name = TransferSlip.spoken(field.customerInput);
    final example = TransferSlip.spoken(field.customerPlaceholder);

    return CustomTextFieldWidget(
        controller: written,
        required: field.isRequired == 1,
        labelText: name,
        hintText: example == name ? null : example,
        validator: (value) => field.isRequired == 1
            ? ValidateCheck.validateEmptyText(value, 'write_this_field')
            : null);
  }
}
