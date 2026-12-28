import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The total in the bar at the foot of the basket and of the checkout. It goes to its new figure
/// when the shop has answered, and is dimmed while the shop is asked.
class LavkooBarTotal extends StatelessWidget {
  const LavkooBarTotal(this.total, {super.key, this.isAsking = false});

  final double total;
  final bool isAsking;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isTaxInside =
        context.read<SplashController>().configModel?.systemTaxIncludeStatus ==
            1;
    String write(double amount) => PriceConverter.convertPrice(context, amount);

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(text: getTranslated('total_price', context), children: [
              if (isTaxInside)
                TextSpan(text: ' ${getTranslated('inc_vat_tax', context)}'),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textRegular.copyWith(
                fontSize: 13, height: 1.3, color: palette.mutedText),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedOpacity(
              duration: LavkooMotion.of(context).duration * .6,
              opacity: isAsking ? .5 : 1,
              child: LavkooCount(
                value: total,
                text: write(total),
                write: write,
                builder: (context, words) =>
                    LavkooMoney(words, size: 25, color: palette.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
