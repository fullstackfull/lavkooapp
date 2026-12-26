import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// How loudly a button of a section speaks.
enum ThemeButtonKind { primary, outline, quiet, underlined }

/// The button of a section, or of one thing in it, which leads where the server says its link does.
class ThemeButton extends StatelessWidget {
  const ThemeButton._({
    required this.label,
    required this.action,
    required this.kind,
    required this.height,
    required this.fontSize,
    required this.color,
    required this.ink,
    required this.isOnPicture,
    required this.isWide,
  });

  final String label;
  final ThemeAction action;
  final ThemeButtonKind kind;
  final double height;
  final double fontSize;

  /// The button's own colour and its letters', on a ground where the look's button is not seen. A
  /// quiet one is letters only, in its own colour.
  final Color? color;
  final Color? ink;

  /// Whether it stands on a picture, whose colours it is kept apart from by a line.
  final bool isOnPicture;

  /// Whether it fills the room it is given. Any other is as wide as its words need.
  final bool isWide;

  static const Color _ivory = Color(0xFFFFFDF7);

  static const ThemeActionResolver _actions = ThemeActionResolver();

  /// The button of [settings], saying [usual] where its merchant wrote nothing on it, or null
  /// where it leads nowhere this app can go.
  static Widget? of(
    BuildContext context,
    ThemeSettings settings, {
    required String usual,
    String labelKey = 'button_text',
    ThemeAction? action,
    ThemeButtonKind kind = ThemeButtonKind.primary,
    double height = 48,
    double fontSize = 15,
    Color? color,
    Color? ink,
    bool isOnPicture = false,
    bool isWide = false,
  }) {
    final leads =
        settings.action.isNone ? action ?? ThemeAction.none : settings.action;
    if (!_actions.isNavigable(leads)) return null;

    return ThemeButton._(
      label: settings.string(labelKey) ?? getTranslated(usual, context) ?? '',
      action: leads,
      kind: kind,
      height: height,
      fontSize: fontSize,
      color: color,
      ink: ink,
      isOnPicture: isOnPicture,
      isWide: isWide,
    );
  }

  /// The quieter button beside the first one, leading to its own place.
  static Widget? second(BuildContext context, ThemeSettings settings,
          {Color? color, double fontSize = 15}) =>
      of(
        context,
        ThemeSettings(
            {...settings.raw, 'action': settings.raw['second_action']}),
        usual: 'read_more',
        labelKey: 'second_button_text',
        kind: ThemeButtonKind.quiet,
        color: color,
        fontSize: fontSize,
      );

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    void go() => _actions.go(context, action);

    if (kind == ThemeButtonKind.primary || kind == ThemeButtonKind.outline) {
      final button = LavkooButton(
        look: style.look,
        label: label,
        onTap: go,
        isQuiet: kind == ThemeButtonKind.outline,
        height: height,
        fontSize: fontSize,
        color: color,
        textColor: ink,
        rim: isOnPicture ? _ivory : null,
        air: 24,
      );
      return isWide
          ? button
          : ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 96),
              child: IntrinsicWidth(child: button));
    }

    final isUnderlined = kind == ThemeButtonKind.underlined;
    final letters = color ?? (isUnderlined ? style.textPrimary : style.primary);
    final words = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: letters,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        decoration: isUnderlined ? null : TextDecoration.underline,
        decorationColor: letters,
      ),
    );
    return TextButton(
      onPressed: go,
      style: TextButton.styleFrom(
        minimumSize: Size(48, height < 48 ? 48 : height),
        padding: EdgeInsets.symmetric(horizontal: isUnderlined ? 2 : 8),
        foregroundColor: letters,
      ),
      child: isUnderlined
          ? DecoratedBox(
              decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: style.accent, width: 2))),
              child: Padding(
                  padding: const EdgeInsets.only(bottom: 4), child: words),
            )
          : words,
    );
  }
}
