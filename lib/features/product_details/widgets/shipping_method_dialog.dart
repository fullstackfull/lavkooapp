import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Asks by which way a product that is bought past the basket shall come, before its checkout is
/// opened.
class ChooseShippingMethodDialog extends StatefulWidget {
  const ChooseShippingMethodDialog(this.shippingMethodList, this.cart,
      this.choices, this.variationIndexes, this.callback,
      {super.key});

  final List<ShippingMethodModel> shippingMethodList;
  final CartModelBody cart;
  final List<ChoiceOptions> choices;
  final List<int>? variationIndexes;

  /// Called with what the shop answered, once this sheet has gone.
  final void Function(BuildContext context, CartModel cart, double shippingCost)
      callback;

  @override
  State<ChooseShippingMethodDialog> createState() =>
      _ChooseShippingMethodDialogState();
}

class _ChooseShippingMethodDialogState
    extends State<ChooseShippingMethodDialog> {
  int? _chosen;
  String? _refusal;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('choose_shipping_method', context),
        action: Column(mainAxisSize: MainAxisSize.min, children: [
          OrderRefusal(_refusal),
          LavkooOrderButton(
            look: LavkooLook.of(context),
            label: getTranslated('proceed_to_checkout', context) ?? '',
            failedLabel: getTranslated('try_again', context),
            height: 54,
            onOrder: _goOn,
          ),
        ]),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(children: [
            for (final (index, way) in widget.shippingMethodList.indexed)
              LavkooChoice(
                title: way.title ?? '',
                // As the shop wrote it, in whatever language that was.
                subtitle: switch (way.duration) {
                  final duration? => keptApart(duration),
                  null => null,
                },
                leading: const LavkooMark(icon: Icons.local_shipping_outlined),
                isChosen: _chosen == index,
                onTap: () => _choose(index),
                trailing: LavkooMoney(
                    PriceConverter.convertPrice(context, way.cost),
                    size: 17),
              ),
          ]),
        ),
      );

  void _choose(int index) {
    LavkooTouch.selection();
    setState(() {
      _chosen = index;
      _refusal = null;
    });
  }

  Future<bool?> _goOn() async {
    final chosen = _chosen;
    if (chosen == null) {
      LavkooTouch.error();
      setState(
          () => _refusal = getTranslated('select_shipping_method', context));
      return null;
    }

    final answer = await context.read<CartController>().addToCartAPI(
        widget.cart, context, widget.choices, widget.variationIndexes,
        buyNow: 1,
        shippingMethodExist: 1,
        shippingMethodId: widget.shippingMethodList[chosen].id,
        isQuiet: true);
    if (!mounted) return answer.isDone;
    if (!answer.isDone) {
      setState(() => _refusal = answer.refusal);
      return false;
    }

    final told = answer.response?.data;
    Navigator.of(context).pop();
    widget.callback(Get.context!, CartModel.fromJson(told['cart']),
        double.tryParse('${told['cart_shipping_cost']}') ?? 0);
    return true;
  }
}
