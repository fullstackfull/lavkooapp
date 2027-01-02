import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// That the price above is a business's own and, where more pieces cost less each, the steps it goes down by. The step that is reached is lit.
/// Nothing for everybody else.
class WholesalePrices extends StatelessWidget {
  const WholesalePrices({super.key, required this.choice});

  final ProductChoice choice;

  @override
  Widget build(BuildContext context) {
    final steps = choice.wholesaleSteps;
    if (steps.isEmpty) return const SizedBox.shrink();
    final look = LavkooLook.of(context);
    final reached = choice.wholesaleStep;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.storefront_outlined,
              size: 20, color: look.garden.sandText),
          const SizedBox(width: 6),
          Flexible(
            child: Text(getTranslated('your_wholesale_price', context)!,
                style: textBold.copyWith(
                    fontSize: 15, color: look.garden.sandText)),
          ),
        ]),
        if (steps.length > 1 || steps.first.from > 1) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final step in steps)
              _Step(
                  from: step.from,
                  written: PriceConverter.convertPrice(context, step.price),
                  isReached: step == reached),
          ]),
        ],
      ]),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(
      {required this.from, required this.written, required this.isReached});

  final int from;
  final String written;
  final bool isReached;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;

    return MergeSemantics(
      child: Semantics(
        selected: isReached,
        child: Container(
          constraints: const BoxConstraints(minWidth: 96),
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
          decoration: BoxDecoration(
            color: isReached ? garden.goodFill : garden.fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isReached ? garden.good : garden.line),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                getTranslated('from_so_many', context)!
                    .replaceFirst('%s', countedWords(context, from, 'pieces')),
                style:
                    textMedium.copyWith(fontSize: 14, color: garden.secondInk)),
            const SizedBox(height: 2),
            LavkooMoney(written, size: 19, color: look.palette.text),
          ]),
        ),
      ),
    );
  }
}
