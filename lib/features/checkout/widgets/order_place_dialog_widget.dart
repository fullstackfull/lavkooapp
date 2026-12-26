import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';

class OrderPlaceDialogWidget extends StatelessWidget {
  final bool isFailed;
  final double rotateAngle;
  final IconData icon;
  final String? title;
  final String? description;
  const OrderPlaceDialogWidget(
      {super.key,
      this.isFailed = false,
      this.rotateAngle = 0,
      required this.icon,
      required this.title,
      required this.description});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final color = isFailed
        ? palette.error
        : icon == Icons.schedule
            ? palette.warning
            : palette.success;

    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: look.cardCorners),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .12), shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: color),
          ),
          const SizedBox(height: 16),
          Text(title!,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 19, height: 1.35, color: palette.text)),
          const SizedBox(height: 8),
          Text(description!,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.7, color: palette.mutedText)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
                buttonText: getTranslated('ok', context),
                onTap: () => Navigator.pop(context)),
          ),
        ]),
      ),
    );
  }
}
