import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class AmountDueCard extends StatelessWidget {
  final String price;
  final String title;
  final String description;
  final String? buttonText;
  final Function? onTap;
  final bool? showButton;

  const AmountDueCard({
    super.key,
    required this.price,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onTap,
    this.showButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPanel(
      color: Color.alphaBlend(
          palette.warning.withValues(alpha: .1), palette.surface),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const LavkooMark(icon: Icons.account_balance_wallet_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: textBold.copyWith(
                        fontSize: 14, color: palette.mutedText)),
                Text(price,
                    style: tajawalBlack.copyWith(
                        fontSize: 26, height: 1.3, color: palette.text)),
                Text(description,
                    style: textRegular.copyWith(
                        fontSize: 13, height: 1.5, color: palette.mutedText)),
              ],
            ),
          ),
        ]),
        if (showButton!) ...[
          const SizedBox(height: 14),
          CustomButton(buttonText: buttonText!, onTap: () => onTap!()),
        ],
      ]),
    );
  }
}
