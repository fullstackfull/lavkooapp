import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class AmountWidget extends StatelessWidget {
  final String? title;
  final String amount;
  final bool? isTitleBlack;
  final double? fontSize;
  final TextStyle? titleStyle;
  final TextStyle? amountStyle;
  final bool isPaid;
  final bool isReturned;

  const AmountWidget({
    super.key,
    required this.title,
    required this.amount,
    this.isTitleBlack = false,
    this.fontSize,
    this.titleStyle,
    this.amountStyle,
    this.isPaid = false,
    this.isReturned = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isStrong = isTitleBlack ?? false;
    final style = isStrong
        ? textBold.copyWith(fontSize: fontSize ?? 15, color: palette.text)
        : textRegular.copyWith(
            fontSize: fontSize ?? 14, color: palette.mutedText);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(title ?? '', style: titleStyle ?? style),
              if (isPaid)
                LavkooStatus(getTranslated('paid', context) ?? '',
                    tone: LavkooTone.good),
              if (isReturned)
                LavkooStatus(getTranslated('returned', context) ?? '',
                    tone: LavkooTone.good),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(amount,
              textAlign: TextAlign.end,
              style: amountStyle ??
                  (isStrong ? tajawalHeavy : textMedium).copyWith(
                      fontSize: fontSize ?? (isStrong ? 16 : 14),
                      color: palette.text)),
        ),
      ]),
    );
  }
}
