import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:provider/provider.dart';

TextStyle get titilliumRegular => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontWeight: FontWeight.w400,
      fontSize: 12,
    );
TextStyle get titleRegular => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontWeight: FontWeight.w500,
      fontSize: 14,
    );
TextStyle get titleHeader => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontWeight: FontWeight.w600,
      fontSize: 16,
    );
TextStyle get titilliumSemiBold => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );

TextStyle get titilliumBold => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
TextStyle get titilliumItalic => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.italic,
    );

TextStyle get textRegular => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontWeight: FontWeight.w400,
      fontSize: 14,
    );

TextStyle get textMedium => TextStyle(
    fontFamily: WornLook.family,
    fontFamilyFallback: WornLook.familyFallback,
    fontSize: 14,
    fontWeight: FontWeight.w500);
TextStyle get textBold => TextStyle(
    fontFamily: WornLook.family,
    fontFamilyFallback: WornLook.familyFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600);

// Direction B: Tajawal carries prices, CTAs and headlines; IBM Plex stays the body voice.
TextStyle get robotoBold => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );

/// Lines of [style] that stand on one height beside each other, whether there is a space in them or not: the space comes out of another
/// family than the Arabic letters and moves their line.
StrutStyle evenLines(TextStyle style) =>
    StrutStyle.fromTextStyle(style, forceStrutHeight: true);

TextStyle get tajawalHeavy => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    );

TextStyle get tajawalBlack => TextStyle(
      fontFamily: WornLook.family,
      fontFamilyFallback: WornLook.familyFallback,
      fontSize: 16,
      fontWeight: WornLook.look.typography.headingWeight,
    );

/// Lines exactly as high as [style] says. Without it a line that mixes the Arabic letters with the
/// Latin ones of another font is higher than its neighbours, and what counted on its height is not
/// high enough.
StrutStyle exactLines(TextStyle style) =>
    StrutStyle.fromTextStyle(style, forceStrutHeight: true);

class ThemeShadow {
  static List<BoxShadow> getShadow(BuildContext context) {
    List<BoxShadow> boxShadow = [
      BoxShadow(
          color: Provider.of<ThemeController>(context, listen: false).darkTheme
              ? Colors.black26
              : Theme.of(context).primaryColor.withValues(alpha: .075),
          blurRadius: 5,
          spreadRadius: 1,
          offset: const Offset(1, 1))
    ];
    return boxShadow;
  }
}
