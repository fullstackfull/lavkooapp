import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A door of the account page with what is behind it: a balance, a number of points or orders, or a count of what waits.
class SquareButtonWidget extends StatelessWidget {
  const SquareButtonWidget(
      {super.key,
      required this.image,
      required this.title,
      required this.count,
      required this.hasCount,
      this.isWallet = false,
      this.balance,
      this.isLoyalty = false,
      this.onTap});

  final String image;
  final String? title;
  final int count;
  final bool hasCount;

  /// Whether [balance] is shown, as money unless [isLoyalty] says that it counts points or orders.
  final bool isWallet;
  final double? balance;
  final bool isLoyalty;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final amount = isWallet
        ? isLoyalty
            ? (balance ?? 0).toStringAsFixed(0)
            : balance == null
                ? '0'
                : PriceConverter.convertPrice(context, balance)
        : hasCount
            ? '$count'
            : null;

    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: PaneDecoration.of(look),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: look.cardCorners,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Image.asset(image,
                        color: palette.accent, width: 22, height: 22),
                    const Spacer(),
                    if (!isWallet && amount != null) _amount(amount, palette),
                  ]),
                  const SizedBox(height: 12),
                  if (isWallet && amount != null) _amount(amount, palette),
                  Text(title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textMedium.copyWith(
                          fontSize: 13,
                          color: amount == null
                              ? palette.text
                              : palette.mutedText)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _amount(String amount, ExperiencePalette palette) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(amount,
            style: tajawalBlack.copyWith(fontSize: 19, color: palette.text)),
      );
}
