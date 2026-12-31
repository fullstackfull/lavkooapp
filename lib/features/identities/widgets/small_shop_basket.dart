import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What lies in the basket of the app, at the foot of a small shop: how many, what they come to, and with whom the order is. It leads to
/// the one basket there is, and takes no place while that is empty.
class SmallShopBasket extends StatelessWidget {
  const SmallShopBasket({super.key});

  /// From how large letters on the button stands under the words.
  static const double _largeLetters = 1.35;

  @override
  Widget build(BuildContext context) {
    final lines = context.watch<CartController>().cartList;
    if (lines.isEmpty) return const SizedBox.shrink();

    final look = LavkooLook.of(context);
    final palette = look.palette;
    final shop = context.watch<SplashController>().configModel?.companyName;
    final worth = lines.fold(0.0, (sum, line) => sum + CartGroup.worthOf(line));
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > _largeLetters;

    final said = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
              '${getTranslated('in_your_basket', context)}: '
              '${keptApart('${lines.length}')}',
              style: textMedium.copyWith(
                  fontSize: 14, height: 1.4, color: palette.text)),
          LavkooMoney(PriceConverter.convertPrice(context, worth), size: 20),
          if (shop != null && shop.isNotEmpty)
            Text(
                getTranslated('your_order_is_with', context)!
                    .replaceFirst('{shop}', keptApart(shop)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.4, color: palette.mutedText)),
        ],
      ),
    );
    final button = LavkooButton(
      look: look,
      label: getTranslated('to_the_basket', context)!,
      onTap: () => RouterHelper.getCartScreenRoute(action: RouteAction.push),
    );

    return LavkooActionBar(
      child: isLarge
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              said,
              const SizedBox(height: 10),
              button,
            ])
          : Row(children: [
              const SizedBox(width: 6),
              Expanded(child: said),
              const SizedBox(width: 12),
              Flexible(child: button),
            ]),
    );
  }
}
