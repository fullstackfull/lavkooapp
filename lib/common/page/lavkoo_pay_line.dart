import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The total and the button it belongs to, in the bar at the foot of the basket and of the checkout. They share the line in halves; an amount
/// too long for its half has the line to itself, and the button the whole width under it.
///
/// The total goes to its new figure when the shop has answered, and is dimmed while the shop is asked.
class LavkooPayLine extends StatelessWidget {
  const LavkooPayLine({
    super.key,
    required this.total,
    required this.button,
    this.isAsking = false,
  });

  final double total;
  final Widget button;
  final bool isAsking;

  static const double _size = 25;

  /// The smallest share at which the currency can still be read.
  static const double _legible = .84;
  static const double _between = 12;
  static const double _beforeTheTotal = 6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, room) {
        final half = (room.maxWidth - _between) / 2;
        final amount = LavkooMoney(_write(context, total), size: _size);
        final isLong =
            amount.widthIn(context) * _legible > half - _beforeTheTotal;
        final each = isLong ? room.maxWidth : half;

        return Wrap(
          spacing: _between,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(width: each, child: _total(context, each, isLong: isLong)),
            SizedBox(width: each, child: button),
          ],
        );
      });

  Widget _total(BuildContext context, double width, {required bool isLong}) =>
      Padding(
        padding: EdgeInsetsDirectional.only(
            start: _beforeTheTotal, end: isLong ? _beforeTheTotal : 0),
        child: Flex(
          direction: isLong ? Axis.horizontal : Axis.vertical,
          mainAxisSize: isLong ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment:
              isLong ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          spacing: isLong ? 10 : 0,
          children: [
            Expanded(flex: isLong ? 1 : 0, child: _name(context)),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width * (isLong ? .76 : 1)),
              child: _figure(context),
            ),
          ],
        ),
      );

  Widget _name(BuildContext context) {
    final isTaxInside =
        context.read<SplashController>().configModel?.systemTaxIncludeStatus ==
            1;

    return Text.rich(
      TextSpan(text: getTranslated('total_price', context), children: [
        if (isTaxInside)
          TextSpan(text: ' ${getTranslated('inc_vat_tax', context)}'),
      ]),
      style: textRegular.copyWith(
          fontSize: 13,
          height: 1.3,
          color: LavkooLook.of(context).palette.mutedText),
    );
  }

  Widget _figure(BuildContext context) => AnimatedOpacity(
        duration: LavkooMotion.of(context).duration * .6,
        opacity: isAsking ? .5 : 1,
        child: LavkooCount(
          value: total,
          text: _write(context, total),
          write: (amount) => _write(context, amount),
          builder: (context, words) => LavkooMoney(words,
              size: _size, color: LavkooLook.of(context).palette.text),
        ),
      );

  static String _write(BuildContext context, double amount) =>
      PriceConverter.convertPrice(context, amount);
}
