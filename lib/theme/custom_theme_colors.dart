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

  static Color get primary =>
      WornLook.color(const Color(0xFF063523), (look) => look.primary);

  /// What is chosen on a dark sheet, where the app has always drawn it in white.
  static Color get chosenOnDark =>
      WornLook.color(Colors.white, (look) => look.primary);

  /// Words and icons on [primary] and on the brand gradients.
  static Color get onPrimary =>
      WornLook.color(Colors.white, (look) => look.onPrimary);
  static Color get blue =>
      WornLook.color(const Color(0xFF1F7A55), (look) => look.success);
  static Color get magenta =>
      WornLook.color(const Color(0xFF0B5A3A), (look) => look.primary);
  static Color get ink =>
      WornLook.color(const Color(0xFF04170F), (look) => look.text);
  static Color get inkSoft =>
      WornLook.color(const Color(0xFF0F2E22), (look) => look.text);
  static Color get surface =>
      WornLook.color(const Color(0xFFF4F8F6), (look) => look.surfaceAlt);
  static Color get surfaceDeep =>
      WornLook.color(const Color(0xFFE6F0EB), (look) => look.surfaceAlt);
  static Color get mutedText =>
      WornLook.color(const Color(0xFF7A8B83), (look) => look.mutedText);
  static const Color star = Color(0xFFF5A623);
  static Color get hairline => WornLook.color(
      const Color(0x1704170F), (look) => look.border); // rgba(20,8,46,.09)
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
    return look == null ? null : gradient(look);
  }
}
