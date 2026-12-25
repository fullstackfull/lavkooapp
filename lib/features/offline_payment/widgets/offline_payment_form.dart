import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:provider/provider.dart';

/// Paying outside the app: which account, where to send the money, how much, and what the customer writes of the transfer they made.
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

  static String _spoken(String? key) =>
      '$key'.replaceAll('_', ' ').capitalize();

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final checkout = context.watch<CheckoutController>();
    final methods = checkout.offlinePaymentModel?.offlineMethods ?? const [];
    if (methods.isEmpty) return const SizedBox.shrink();
    final method = methods[chosen];
    final asked = method.methodInformations ?? const [];

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Text(getTranslated('offline_payment_helper_text', context)!,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.7, color: palette.mutedText)),
      ),
      if (methods.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Row(children: [
            for (final (index, one) in methods.indexed)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: LavkooChip(one.methodName ?? '',
                    isOn: index == chosen, onTap: () => onChoose(index)),
              ),
          ]),
        ),
      LavkooPanel(
        title: method.methodName ?? '',
        trailing: LavkooStatus(getTranslated('pay_on_this_account', context)!,
            tone: LavkooTone.good),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final field in method.methodFields ?? const [])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_spoken(field.inputName ?? ''),
                        style: textRegular.copyWith(
                            fontSize: 12.5, color: palette.mutedText)),
                    SelectableText(_spoken(field.inputData ?? ''),
                        style: textBold.copyWith(
                            fontSize: 15, color: palette.text)),
                  ]),
            ),
          Divider(height: 18, color: palette.border),
          Row(children: [
            Expanded(
              child: Text(getTranslated('amount', context)!,
                  style: textRegular.copyWith(
                      fontSize: 14, color: palette.mutedText)),
            ),
            Text(amount,
                style: tajawalBlack.copyWith(
                    fontSize: 20, color: palette.primary)),
          ]),
        ]),
      ),
      LavkooPanel(
        title: getTranslated('payment_info', context),
        child: Form(
          key: formKey,
          child: Column(children: [
            for (final (index, field) in asked.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: CustomTextFieldWidget(
                    controller: checkout.inputFieldControllerList[index],
                    required: field.isRequired == 1,
                    labelText: _spoken(field.customerInput),
                    hintText: _spoken(field.customerPlaceholder),
                    validator: (value) => field.isRequired == 1
                        ? ValidateCheck.validateEmptyText(
                            value, _spoken(field.customerInput))
                        : null),
              ),
            CustomTextFieldWidget(
                controller: note,
                labelText: getTranslated('note', context),
                hintText: getTranslated('note', context)),
          ]),
        ),
      ),
    ]);
  }
}
