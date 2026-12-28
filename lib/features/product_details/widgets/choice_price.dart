import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// What one of [choice] costs today, as the money writer writes it.
String writtenPriceOf(BuildContext context, ProductChoice choice) =>
    PriceConverter.convertPrice(context, choice.price,
        discount: choice.discount, discountType: choice.discountType);

/// What all of [choice] costs together.
String writtenTotalOf(BuildContext context, ProductChoice choice) =>
    PriceConverter.convertPrice(
        context,
        (PriceConverter.convertWithDiscount(context, choice.price,
                    choice.discount, choice.discountType) ??
                0) *
            choice.quantity);

/// The price of the kind that is chosen, going over to the next one's, with what it cost before and
/// how much is taken off beside it.
class ChoicePrice extends StatelessWidget {
  const ChoicePrice({super.key, required this.choice, this.size = 34});

  final ProductChoice choice;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final price = choice.price;
    if (price == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LavkooCount(
          value: PriceConverter.convertWithDiscount(
                  context, price, choice.discount, choice.discountType) ??
              price,
          text: writtenPriceOf(context, choice),
          write: (value) => PriceConverter.convertPrice(context, value),
          builder: (context, words) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LavkooMoney(words,
                size: size, color: palette.text, smallColor: palette.text),
          ),
        ),
        if (choice.discount > 0)
          LavkooFormerPrice(PriceConverter.convertPrice(context, price),
              size: (size * .46).clamp(14, 18)),
        if (choice.saving case final saving?)
          LavkooSaving(LavkooSaving.written(saving)),
      ],
    );
  }
}
