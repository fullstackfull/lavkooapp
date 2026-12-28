import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The approved brand palette (Direction B — Dynamic Marketplace).
///
/// Single source for the guideline colours so a widget never re-types a hex.
/// Server-published theme tokens (ThemeStyle) still win inside App Builder
/// sections; these are the app-side fallback and the chrome palette. Under a
/// theme on the signature engine every name answers the look's own role.
class BrandColors {
  BrandColors._();

  static Color get primary => WornLook.palette.primary;

  /// What is chosen on a dark sheet, where the app has always drawn it in white.
  static Color get chosenOnDark => WornLook.palette.primary;

  /// Words and icons on [primary] and on the brand gradients.
  static Color get onPrimary => WornLook.palette.onPrimary;
  static Color get blue => WornLook.palette.success;
  static Color get magenta => WornLook.palette.primary;
  static Color get ink => WornLook.palette.text;
  static Color get inkSoft => WornLook.palette.text;
  static Color get surface => WornLook.palette.surfaceAlt;
  static Color get surfaceDeep => WornLook.palette.surfaceAlt;
  static Color get mutedText => WornLook.palette.mutedText;
  static Color get star => WornLook.look.garden.sand;
  static Color get hairline => WornLook.palette.border; // rgba(20,8,46,.09)
}

/// The three approved gradients from the brand guidelines.
class BrandGradients {
  BrandGradients._();

  /// Primary 140°: violet → blue. Headers, primary buttons, «أضف».
  static LinearGradient get primary =>
      _worn((look) => look.glow(look.palette.primary)) ??
      LinearGradient(
        begin: const Alignment(-0.64, -0.77),
        end: const Alignment(0.64, 0.77),
        colors: [BrandColors.primary, BrandColors.blue],
      );

  /// Flash strip: blue → magenta. Flash-deal sections and urgency accents.
  static LinearGradient get flash =>
      _worn((look) => look.glow(look.palette.primary)) ??
      LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [BrandColors.blue, BrandColors.magenta],
      );

  /// Dark cover 155°: deep violet campaign background.
  static LinearGradient get campaign =>
      _worn((look) => look.glow(look.palette.primary)) ??
      const LinearGradient(
        begin: Alignment(-0.42, -0.91),
        end: Alignment(0.42, 0.91),
        colors: [Color(0xFF0D5A3C), Color(0xFF0B4A31), Color(0xFF08402B)],
        stops: [0.0, 0.45, 0.85],
      );

  static LinearGradient? _worn(
      LinearGradient Function(LavkooLook look) gradient) {
    final look = WornLook.look;
    return gradient(look);
  }
}
