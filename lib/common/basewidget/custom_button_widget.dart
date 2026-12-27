import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class CustomButton extends StatelessWidget {
  final Function()? onTap;
  final String? buttonText;
  final bool isBuy;
  final bool isBorder;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final Color? loadingColor;
  final double? radius;
  final double? fontSize;
  final String? leftIcon;
  final double? borderWidth;
  final bool isLoading;
  final double buttonHeight;

  const CustomButton({
    super.key,
    this.onTap,
    required this.buttonText,
    this.isBuy = false,
    this.isBorder = false,
    this.backgroundColor,
    this.radius,
    this.textColor,
    this.fontSize,
    this.leftIcon,
    this.borderColor,
    this.loadingColor = Colors.white,
    this.borderWidth,
    this.isLoading = false,
    this.buttonHeight = 45,
  });

  /// The button in the shop's look, with the colours a caller asked for by hand given the role they
  /// stand for.
  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isWhite = backgroundColor == Colors.white;
    final isDanger = backgroundColor == palette.error;

    return LavkooButton(
      look: look,
      label: buttonText ?? '',
      onTap: onTap,
      stage: isLoading ? ButtonStage.working : ButtonStage.ready,
      stageLabel: getTranslated('loading', context),
      isQuiet: isBorder || isWhite,
      color: isWhite ? palette.surface : backgroundColor,
      borderColor: borderColor,
      textColor: isDanger
          ? (look.isDark ? palette.background : Colors.white)
          : backgroundColor == null && textColor == Colors.white
              ? null
              : textColor,
      icon: leftIcon == null ? null : Image.asset(leftIcon!, width: 20),
      fontSize: fontSize ?? 15,
      // A finger needs 48; a button a caller made small on purpose sits in a row that is.
      height: buttonHeight < 45 ? buttonHeight : math.max(48, buttonHeight),
    );
  }
}
