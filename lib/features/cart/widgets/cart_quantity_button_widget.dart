import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class CartQuantityButton extends StatelessWidget {
  final CartModel? cartModel;
  final bool isIncrement;
  final int? quantity;
  final int index;
  final int? maxQty;
  final int? minimumOrderQuantity;
  final bool? digitalProduct;
  const CartQuantityButton(
      {super.key,
      required this.isIncrement,
      required this.quantity,
      required this.index,
      required this.maxQty,
      required this.cartModel,
      this.minimumOrderQuantity,
      this.digitalProduct});

  @override
  Widget build(BuildContext context) {
    final isDelete = !isIncrement && quantity! == minimumOrderQuantity!;
    return Consumer<CartController>(builder: (context, cartProvider, _) {
      return InkWell(
        onTap: () {
          if (!isIncrement && quantity! > minimumOrderQuantity!) {
            cartProvider.updateCartProductQuantity(
                cartModel!.id, cartModel!.quantity! - 1, context, false, index);
          } else if ((isIncrement && quantity! < maxQty!) ||
              (isIncrement && digitalProduct!)) {
            cartProvider.updateCartProductQuantity(
                cartModel!.id, cartModel!.quantity! + 1, context, true, index);
          } else if (isIncrement && quantity! == maxQty!) {
            showCustomSnackBarWidget(
                getTranslated('out_of_stock', context), context,
                snackBarType: SnackBarType.warning);
          } else {
            cartProvider.removeFromCartAPI(cartModel!.id, index);
          }
        },
        customBorder: const CircleBorder(),
        child: Semantics(
          button: true,
          label: getTranslated(
              isIncrement ? 'more_of_it' : (isDelete ? 'delete' : 'less_of_it'),
              context),
          child: SizedBox.square(
            dimension: 44,
            child: Icon(
                isIncrement
                    ? Icons.add_rounded
                    : isDelete
                        ? Icons.delete_outline_rounded
                        : Icons.remove_rounded,
                color: isDelete
                    ? LavkooLook.of(context).palette.error
                    : LavkooLook.of(context).palette.primary,
                size: 20),
          ),
        ),
      );
    });
  }
}
