import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/dark_theme.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_page_transition.dart';
import 'package:syriapharmacy/theme/light_theme.dart';

/// The app's theme: the shop's look where it published one, and the app's own where it did not.
ThemeData appTheme({
  required bool isDark,
  required String languageCode,
  Experience? experience,
  Color? primaryColor,
  Color? secondaryColor,
}) {
  if (experience == null) {
    return isDark
        ? dark(primaryColor: primaryColor, secondaryColor: secondaryColor)
        : light(primaryColor: primaryColor, secondaryColor: secondaryColor);
  }

  return signatureTheme(
    LavkooLook(experience, isDark ? Brightness.dark : Brightness.light),
    languageCode: languageCode,
  );
}

/// Every control of Material, dressed in a look.
///
/// The names older screens read their colours by (`cardColor`, `hintColor`, `highlightColor`, the
/// scheme's containers) are given the role they are used for in this app, which is not always the
/// one Material gave them.
ThemeData signatureTheme(LavkooLook look, {required String languageCode}) {
  final palette = look.palette;
  final shape = look.shape;
  final type = look.typography;
  final isDark = look.isDark;
  final motion = LavkooMotion.measured(look.experience.motion);
  final pageTime = motion.allows(MotionFeature.page) ||
          motion.allows(MotionFeature.productImage)
      ? motion.duration
      : Duration.zero;
  final onSurfaceFaint = Color.lerp(palette.surfaceAlt, palette.mutedText, .4)!;

  final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(shape.radiusButton));
  final sheetCorners =
      BorderRadius.vertical(top: Radius.circular(shape.radiusCard + 4));
  final buttonText = TextStyle(
    fontFamily: type.family(languageCode),
    fontFamilyFallback: const ['Tajawal'],
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  OutlineInputBorder inputBorder(Color color, [double extra = 0]) =>
      OutlineInputBorder(
        borderRadius: look.inputCorners,
        borderSide: BorderSide(color: color, width: shape.borderWidth + extra),
      );

  final scheme = ColorScheme(
    brightness: look.brightness,
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    primaryContainer: palette.surfaceAlt,
    onPrimaryContainer: palette.text,
    secondary: palette.success,
    onSecondary: palette.onPrimary,
    secondaryContainer: palette.surfaceAlt,
    onSecondaryContainer: palette.text,
    tertiary: palette.surfaceAlt,
    onTertiary: palette.surfaceAlt,
    tertiaryContainer: palette.surfaceAlt,
    onTertiaryContainer: palette.success,
    error: palette.error,
    onError: isDark ? palette.background : Colors.white,
    surface: palette.surface,
    onSurface: palette.text,
    onSurfaceVariant: palette.mutedText,
    surfaceContainerLowest: palette.background,
    surfaceContainerLow: palette.surface,
    surfaceContainer: palette.surface,
    surfaceContainerHigh: palette.surface,
    surfaceContainerHighest: palette.surfaceAlt,
    outline: palette.success,
    outlineVariant: palette.border,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: palette.text,
    onInverseSurface: palette.background,
    surfaceTint: Colors.transparent,
  );

  TextStyle words(double size, FontWeight weight, Color color) => TextStyle(
      fontSize: size, fontWeight: weight, color: color, letterSpacing: 0);

  return ThemeData(
    brightness: look.brightness,
    colorScheme: scheme,
    fontFamily: type.family(languageCode),
    fontFamilyFallback: const ['Tajawal'],
    primaryColor: palette.primary,
    scaffoldBackgroundColor: palette.background,
    canvasColor: palette.surface,
    cardColor: palette.surface,
    highlightColor: palette.surface,
    hintColor: palette.mutedText,
    disabledColor: onSurfaceFaint,
    dividerColor: palette.border,
    secondaryHeaderColor: palette.surfaceAlt,
    splashColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    hoverColor: palette.primary.withValues(alpha: .05),
    focusColor: palette.primary.withValues(alpha: .12),
    shadowColor: Colors.black.withValues(alpha: .2),
    iconTheme: IconThemeData(color: palette.text, size: shape.iconSize + 4),
    textTheme: TextTheme(
      headlineSmall: words(24, type.headingWeight, palette.text),
      titleLarge: words(20, type.headingWeight, palette.text),
      titleMedium: words(16, type.headingWeight, palette.text),
      titleSmall: words(14, type.headingWeight, palette.text),
      bodyLarge: words(16, type.bodyWeight, palette.text),
      bodyMedium: words(14, type.bodyWeight, palette.text),
      bodySmall: words(12, type.bodyWeight, palette.mutedText),
      labelLarge: words(14, FontWeight.w700, palette.text),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.background,
      foregroundColor: palette.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      hintStyle: TextStyle(color: palette.mutedText),
      labelStyle: TextStyle(color: palette.mutedText),
      border: inputBorder(palette.border),
      enabledBorder: inputBorder(palette.border),
      focusedBorder: inputBorder(palette.primary, .6),
      errorBorder: inputBorder(palette.error),
      focusedErrorBorder: inputBorder(palette.error, .6),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 0,
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.primary,
        side: BorderSide(color: palette.primary),
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.primary,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: palette.primary,
      foregroundColor: palette.onPrimary,
      elevation: 3,
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: look.cardCorners,
        side: BorderSide(color: palette.border, width: shape.borderWidth),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: palette.border,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: sheetCorners),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: look.cardCorners),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: look.inputCorners,
        side: BorderSide(color: palette.border, width: shape.borderWidth),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.surface,
      selectedColor: palette.primary,
      side: BorderSide(color: palette.border),
      labelStyle: TextStyle(color: palette.text, fontSize: 13),
      secondaryLabelStyle: TextStyle(color: palette.onPrimary, fontSize: 13),
      checkmarkColor: palette.onPrimary,
      shape: const StadiumBorder(),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: palette.primary,
      unselectedLabelColor: palette.mutedText,
      indicatorColor: palette.accent,
      dividerColor: palette.border,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: _whenSelected(palette.primary, Colors.transparent),
      checkColor: WidgetStatePropertyAll(palette.onPrimary),
      side: BorderSide(color: palette.mutedText, width: 1.5),
    ),
    radioTheme: RadioThemeData(
      fillColor: _whenSelected(palette.primary, palette.mutedText),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: _whenSelected(palette.onPrimary, palette.mutedText),
      trackColor: _whenSelected(palette.primary, palette.surfaceAlt),
      trackOutlineColor: _whenSelected(palette.primary, palette.border),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.primary,
      linearTrackColor: palette.surfaceAlt,
    ),
    dividerTheme:
        DividerThemeData(color: palette.border, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.text,
      contentTextStyle: TextStyle(color: palette.background),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.primary,
      selectionColor: palette.accent.withValues(alpha: .35),
      selectionHandleColor: palette.primary,
    ),
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      for (final platform in TargetPlatform.values)
        platform: LavkooPageTransitionsBuilder(pageTime),
    }),
    extensions: [look],
  );
}

WidgetStateProperty<Color> _whenSelected(Color selected, Color otherwise) =>
    WidgetStateProperty.resolveWith((states) =>
        states.contains(WidgetState.selected) ? selected : otherwise);
