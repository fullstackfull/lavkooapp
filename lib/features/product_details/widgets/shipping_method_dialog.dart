import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class ChooseShippingMethodDialog extends StatefulWidget {
  final List<ShippingMethodModel>? shippingMethodList;
  final CartModelBody cart;
  final List<ChoiceOptions> choices;
  final List<int>? variationIndexes;
  final Function(BuildContext context, CartModel cart, double shippingCost)
      callback;

  const ChooseShippingMethodDialog(this.shippingMethodList, this.cart,
      this.choices, this.variationIndexes, this.callback,
      {super.key});

  @override
  State<ChooseShippingMethodDialog> createState() =>
      _ChooseShippingMethodDialogState();
}

class _ChooseShippingMethodDialogState
    extends State<ChooseShippingMethodDialog> {
  int? selectedIndex;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('shipping_method', context),
        note: getTranslated('choose_shipping_method', context),
        action: CustomButton(
            isLoading: context.watch<CartController>().addToCartLoading,
            buttonText: getTranslated('proceed_to_checkout', context)!,
            onTap: () {
              if (selectedIndex == null) {
                showCustomSnackBarWidget(
                    getTranslated('select_shipping_method', context), context,
                    snackBarType: SnackBarType.warning);
              } else {
                Provider.of<CartController>(context, listen: false)
                    .addToCartAPI(widget.cart, context, widget.choices,
                        widget.variationIndexes,
                        buyNow: 1,
                        shippingMethodExist: 1,
                        shippingMethodId:
                            widget.shippingMethodList![selectedIndex!].id)
                    .then((value) {
                  if (value.response!.statusCode == 200 &&
                      value.response?.data['status'] == 1) {
                    CartModel cart =
                        CartModel.fromJson(value.response?.data['cart']);
                    widget.callback(
                        Get.context!,
                        cart,
                        double.tryParse(
                            '${value.response?.data['cart_shipping_cost']}')!);
                  } else {
                    showCustomSnackBarWidget(
                        getTranslated(
                            value.response?.data['message'], Get.context!)!,
                        Get.context!,
                        snackBarType: SnackBarType.warning);
                  }
                });
              }
            }),
        child: Column(children: [
          for (final (index, method) in widget.shippingMethodList!.indexed)
            LavkooChoice(
              title: '${method.title}',
              subtitle:
                  '${getTranslated('duration', context)} ${method.duration}',
              isChosen: selectedIndex == index,
              onTap: () => setState(() => selectedIndex = index),
              trailing: Text(PriceConverter.convertPrice(context, method.cost),
                  textDirection: TextDirection.ltr,
                  style: textBold.copyWith(
                      fontSize: 15,
                      color: LavkooLook.of(context).palette.text)),
            ),
        ]),
      );
}
