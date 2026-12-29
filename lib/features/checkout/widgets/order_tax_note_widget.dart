import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/shipping/order_tax.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// Which tax is in the total, under the tax of an order that crosses a border (H-189). Nothing at all under any other order.
class OrderTaxNoteWidget extends StatelessWidget {
  const OrderTaxNoteWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final OrderTax? tax = context.select<CheckoutController, OrderTax?>(
        (CheckoutController checkout) => checkout.orderTax);

    if (tax == null) {
      return const SizedBox.shrink();
    }

    final palette = LavkooLook.of(context).palette;
    final small = textRegular.copyWith(
        fontSize: 13, height: 1.5, color: palette.mutedText);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final words in [tax.rates, tax.standing, tax.soldFrom])
            if (words != null) Text(words, style: small),
          if (tax.notice case final notice?)
            Text(notice, style: small.copyWith(color: palette.warning)),
        ],
      ),
    );
  }
}
