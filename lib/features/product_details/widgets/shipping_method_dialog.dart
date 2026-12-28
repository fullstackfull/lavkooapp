import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/shipping/widgets/way_to_the_door.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// Asks by which way a product that is bought past the basket shall come, before its checkout is
/// opened. The product stands at the head, and each way is the road it would take to the door.
class ChooseShippingMethodDialog extends StatefulWidget {
  const ChooseShippingMethodDialog(this.shippingMethodList, this.cart,
      this.choices, this.variationIndexes, this.callback,
      {super.key, this.name, this.photo});

  final List<ShippingMethodModel> shippingMethodList;
  final CartModelBody cart;
  final List<ChoiceOptions> choices;
  final List<int>? variationIndexes;

  /// What is sent.
  final String? name;
  final String? photo;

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

  /// How often the way was asked for without one being chosen.
  int _timesMissed = 0;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('choose_shipping_method', context),
        note: widget.name,
        trailing: widget.photo == null
            ? null
            : LavkooNiche(
                width: 58,
                height: 70,
                child: CustomImageWidget(image: widget.photo!, drawnWidth: 58)),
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
          padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
          child: LavkooShake(
            refusals: _timesMissed,
            child: Column(children: [
              OrderRefusal(_timesMissed > 0 && _chosen == null
                  ? getTranslated('select_shipping_method', context)
                  : null),
              for (final (index, way) in widget.shippingMethodList.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: WayToTheDoor(way,
                      isChosen: _chosen == index, onTap: () => _choose(index)),
                ),
            ]),
          ),
        ),
      );

  void _choose(int index) => setState(() {
        _chosen = index;
        _refusal = null;
      });

  Future<bool?> _goOn() async {
    final chosen = _chosen;
    if (chosen == null) {
      LavkooTouch.error();
      setState(() => _timesMissed++);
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
