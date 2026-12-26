import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dashboard/widgets/lavkoo_nav_bar.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/basket_flight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The slab a product is bought from: the basket, what the product costs, and the button.
///
/// It says "added" only when it is told so ([isAdded]), which its page does after the server has
/// answered.
class LavkooBuyBar extends StatelessWidget {
  const LavkooBuyBar({
    super.key,
    required this.look,
    required this.onOpenBasket,
    required this.price,
    required this.isAdded,
    required this.onBuy,
  });

  final LavkooLook look;

  final VoidCallback onOpenBasket;
  final String price;
  final bool isAdded;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, inset > 10 ? inset : 10),
      child: LavkooGlass(
        look: look,
        place: GlassPlace.buyBar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(children: [
            LavkooBasket(look: look, onTap: onOpenBasket),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(price,
                    maxLines: 1,
                    style: robotoBold.copyWith(
                        fontSize: 18, color: look.palette.text)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 6,
              child: LavkooButton(
                look: look,
                label: getTranslated('add_to_cart', context) ?? '',
                icon: const Icon(Icons.shopping_bag_outlined),
                stage: isAdded ? ButtonStage.done : ButtonStage.ready,
                stageLabel: getTranslated('added_to_cart', context),
                onTap: onBuy,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The basket at the foot of a page, with how many products are in it.
class LavkooBasket extends StatelessWidget {
  const LavkooBasket({super.key, required this.look, required this.onTap});

  final LavkooLook look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count =
        context.select<CartController, int>((cart) => cart.cartList.length);
    final label = getTranslated('cart', context) ?? '';

    return Semantics(
      button: true,
      label: count == 0 ? label : '$label $count',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        radius: 28,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(alignment: Alignment.center, children: [
            BasketMark(
              child: Icon(Icons.shopping_bag_outlined,
                  size: 25, color: look.palette.text),
            ),
            if (count > 0)
              PositionedDirectional(
                  top: 5, end: 4, child: CountBadge(count: count, look: look)),
          ]),
        ),
      ),
    );
  }
}
