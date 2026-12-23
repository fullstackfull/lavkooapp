import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/shipping/order_tax.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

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

    final TextStyle small =
        textRegular.copyWith(fontSize: Dimensions.fontSizeSmall);

    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraSmall),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (tax.rates != null) Text(tax.rates!, style: small),
          Text(tax.standing, style: small),
          if (tax.soldFrom != null) Text(tax.soldFrom!, style: small),
          if (tax.notice != null)
            Text(tax.notice!,
                style:
                    small.copyWith(color: Theme.of(context).colorScheme.error)),
        ],
      ),
    );
  }
}
