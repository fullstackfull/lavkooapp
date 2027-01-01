import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/pay_plans/widgets/later_under_a_price.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_facts.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_kinds.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_order.dart';
import 'package:syriapharmacy/features/wholesale/widgets/wholesale_prices.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Orders a product from its card, without going to its page: what it is, what it comes in, how
/// many.
class CartBottomSheetWidget extends StatefulWidget {
  const CartBottomSheetWidget(
      {super.key, required this.product, this.callback, this.color});

  final ProductDetailsModel product;

  /// Called once it is in the basket and the sheet has gone.
  final VoidCallback? callback;

  /// The code of the colour it opens with, where one was picked before.
  final String? color;

  @override
  State<CartBottomSheetWidget> createState() => _CartBottomSheetWidgetState();
}

class _CartBottomSheetWidgetState extends State<CartBottomSheetWidget> {
  final GlobalKey<ProductOrderState> _order = GlobalKey();

  ProductDetailsModel get _product => widget.product;

  @override
  void initState() {
    super.initState();
    context.read<ProductDetailsController>().initData(
        _product, _product.minimumOrderQty ?? 1, context,
        color: widget.color);
  }

  void _leave() {
    if (mounted) Navigator.of(context).pop();
  }

  void _added() {
    _leave();
    widget.callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final choice = context.watch<ProductDetailsController>().choiceOf(_product);

    return LavkooSheet(
      action: Column(mainAxisSize: MainAxisSize.min, children: [
        ProductOrder(
            key: _order, choice: choice, onAdded: _added, leave: _leave),
        const SizedBox(height: 8),
        BuyNow(choice: choice, order: _order),
      ]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _WhatItIs(choice: choice),
          LaterForAProduct(choice: choice),
          if (ProductKinds.isOneOf(_product)) ...[
            const SizedBox(height: 22),
            ProductKinds(product: _product),
          ],
          if (choice.least > 1) ...[
            const SizedBox(height: 14),
            ProductFact.least(context, choice.least),
          ],
        ]),
      ),
    );
  }
}

/// The product in its niche, and beside it its name and what the chosen kind costs.
class _WhatItIs extends StatelessWidget {
  const _WhatItIs({required this.choice});

  final ProductChoice choice;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Row(children: [
      SizedBox(
        width: 92,
        height: 116,
        child: LavkooWindow(
          outline: const NicheOutline(foot: 14),
          child: CustomImageWidget(image: choice.photo),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LavkooName(choice.product.name ?? '',
              maxLines: 3,
              style: textBold.copyWith(
                  fontSize: 16, height: 1.4, color: palette.text)),
          const SizedBox(height: 6),
          ChoicePrice(choice: choice, size: 26),
          WholesalePrices(choice: choice),
        ]),
      ),
    ]);
  }
}
