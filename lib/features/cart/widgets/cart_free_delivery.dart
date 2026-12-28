import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_goal.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The way to free delivery: what is still missing in words, and the van on its way to the door.
class CartFreeDelivery extends StatelessWidget {
  const CartFreeDelivery({super.key, required this.offer});

  final FreeDeliveryOrderAmount offer;

  double get _reached => ((offer.percentage ?? 0) / 100).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final isReached = _reached == 1;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AnimatedSwitcher(
        duration: LavkooMotion.of(context).duration,
        layoutBuilder: (current, earlier) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...earlier, if (current != null) current]),
        child: isReached
            ? _said(context, getTranslated('you_got_free_delivery', context)!)
            : _missing(context),
      ),
      const SizedBox(height: 10),
      LavkooGoalBar(
          reached: _reached, label: getTranslated('free_delivery', context)),
    ]);
  }

  Widget _said(BuildContext context, String words) => Text(
        words,
        key: const ValueKey('reached'),
        style: tajawalHeavy.copyWith(
            fontSize: 17,
            height: 1.4,
            color: LavkooLook.of(context).garden.good),
      );

  Widget _missing(BuildContext context) {
    final look = LavkooLook.of(context);
    final need = offer.amountNeed ?? 0;
    final style = textMedium.copyWith(
        fontSize: 15.5, height: 1.4, color: look.palette.text);
    if (need <= 0) {
      return Text(getTranslated('add_more_for_free_delivery', context)!,
          key: const ValueKey('more'), style: style);
    }

    final around =
        getTranslated('left_for_free_delivery', context)!.split('%s');
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: around.first),
        TextSpan(
          text: inOnePiece(PriceConverter.convertPrice(context, need)),
          style: look
              .figure(20, color: look.garden.sandBright)
              .copyWith(fontWeight: FontWeight.w500),
        ),
        TextSpan(text: around.last),
      ]),
      key: const ValueKey('left'),
      style: style,
    );
  }
}
