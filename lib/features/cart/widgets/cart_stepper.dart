import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_stepper.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How many of a line are taken. The shop is asked at every step; what it has not is said instead,
/// and the step below the least there may be takes the line out.
class CartStepper extends StatelessWidget {
  const CartStepper({super.key, required this.line, required this.index});

  final CartModel line;
  final int index;

  static const double _width = 126;

  int get _quantity => line.quantity ?? 1;
  int get _least => line.productInfo?.minimumOrderQty ?? 1;
  int get _there => line.productInfo?.totalCurrentStock ?? 0;

  void _more(BuildContext context) {
    if (line.productType == 'digital' || _quantity < _there) {
      context.read<CartController>().updateCartProductQuantity(
          line.id, _quantity + 1, context, true, index);
      return;
    }
    showCustomSnackBarWidget(stockOf(context, _there), context,
        snackBarType: SnackBarType.warning);
  }

  void _less(BuildContext context) {
    final cart = context.read<CartController>();
    if (_quantity > _least) {
      cart.updateCartProductQuantity(
          line.id, _quantity - 1, context, false, index);
    } else {
      cart.removeFromCartAPI(line.id, index);
    }
  }

  /// What the shop has of something, where it is less than what is wanted.
  static String stockOf(BuildContext context, int there) => there > 0
      ? getTranslated('only_so_many_there', context)!
          .replaceFirst('%s', '$there')
      : getTranslated('out_of_stock', context)!;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: _width,
        child: LavkooStepper(
          look: LavkooLook.of(context),
          quantity: _quantity,
          isRemoving: _quantity <= _least,
          isBusy: (line.increment ?? false) || (line.decrement ?? false),
          onLess: () => _less(context),
          onMore: () => _more(context),
        ),
      );
}
