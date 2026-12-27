import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

/// What stands in here is drawn after dark, whatever the page wears: every control, word and mark
/// that asks for the look below this is given the night's.
class LavkooNight extends StatelessWidget {
  const LavkooNight({super.key, required this.child});

  final Widget child;

  static final Expando<Map<String, ThemeData>> _themes = Expando();

  static ThemeData themeOf(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final language = Localizations.localeOf(context).languageCode;
    return (_themes[night] ??= {})[language] ??=
        signatureTheme(night, languageCode: language);
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeOf(context);
    return Theme(
      data: theme,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: LavkooLook.of(context).night.palette.text),
        child: child,
      ),
    );
  }
}
