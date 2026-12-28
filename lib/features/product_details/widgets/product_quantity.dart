import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_stepper.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How many of the chosen kind are ordered: never fewer than can be, nor more than there are. A
/// count that is typed is held to the same, and [tell] says why.
class ProductQuantity extends StatelessWidget {
  const ProductQuantity(
      {super.key,
      required this.choice,
      required this.isBusy,
      required this.tell});

  final ProductChoice choice;
  final bool isBusy;
  final ValueChanged<String?> tell;

  @override
  Widget build(BuildContext context) {
    final quantity = choice.quantity;
    final canGrow = !choice.isPhysical || quantity < choice.stock;

    return LavkooStepper(
      look: LavkooLook.of(context),
      quantity: quantity,
      isRemoving: false,
      isBusy: isBusy,
      onLess:
          quantity > choice.least ? () => _take(context, quantity - 1) : null,
      onMore: canGrow ? () => _take(context, quantity + 1) : null,
      onWrite: (written) => _write(context, written),
    );
  }

  void _take(BuildContext context, int quantity, {String? why}) {
    tell(why);
    context.read<ProductDetailsController>()
      ..chooseOf(choice.product)
      ..setQuantity(quantity);
  }

  void _write(BuildContext context, int written) {
    if (written < choice.least) {
      _take(context, choice.least,
          why:
              '${getTranslated('to_order_this_item_minimum_order_quantity_is', context)} ${choice.least}');
    } else if (choice.isPhysical && written > choice.stock) {
      _take(context, choice.stock,
          why: getTranslated('quantityProductExceedInStock', context));
    } else {
      _take(context, written);
    }
  }
}
