import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bar_total.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The total of the basket and the way on, in reach of the thumb. While the shop is asked for a
/// change the total stands paler: it is still the one before it.
class CartPayBar extends StatelessWidget {
  const CartPayBar({
    super.key,
    required this.total,
    required this.count,
    required this.isAsking,
    required this.isOffered,
    required this.onTap,
  });

  final double total;

  /// How many products go along.
  final int count;
  final bool isAsking;

  /// Whether this shop takes orders.
  final bool isOffered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LavkooActionBar(
        child: Row(children: [
          Expanded(child: LavkooBarTotal(total, isAsking: isAsking)),
          const SizedBox(width: 12),
          _CheckoutButton(isOffered: isOffered, count: count, onTap: onTap),
        ]),
      );
}

/// Goes on to the order, with how many products go with it.
class _CheckoutButton extends StatelessWidget {
  const _CheckoutButton(
      {required this.isOffered, required this.count, required this.onTap});

  final bool isOffered;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = isOffered ? look.palette.onPrimary : look.palette.mutedText;
    final corners = BorderRadius.circular(look.shape.radiusButton);

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline(corners),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52, minWidth: 148),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: isOffered
              ? Theme.of(context).primaryColor
              : Theme.of(context).disabledColor,
          gradient: isOffered ? look.buttonGradient : null,
          boxShadow: isOffered ? lampShade(look) : null,
          borderRadius: corners,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(getTranslated('checkout', context)!,
                style: textBold.copyWith(fontSize: 15.5, color: ink)),
            if (count > 0) ...[
              const SizedBox(width: 9),
              LavkooRoll(count,
                  write: (count) => '($count)',
                  style: textMedium.copyWith(fontSize: 14, color: ink)),
            ],
          ],
        ),
      ),
    );
  }
}
