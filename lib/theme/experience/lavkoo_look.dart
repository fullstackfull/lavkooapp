import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

/// The look a page is drawn in, carried by its [ThemeData].
///
/// Null wherever the shop's theme is a classic one, and a widget that finds null draws exactly what
/// it drew before looks existed: that is the whole switch between the two engines.
@immutable
class LavkooLook extends ThemeExtension<LavkooLook> {
  const LavkooLook(this.experience, this.brightness);

  final Experience experience;
  final Brightness brightness;

  static LavkooLook? maybeOf(BuildContext context) =>
      Theme.of(context).extension<LavkooLook>();

  bool get isDark => brightness == Brightness.dark;
  ExperiencePalette get palette => experience.palette(brightness);
  ExperienceShape get shape => experience.shape;
  ExperienceGlass get glass => experience.glass;
  ExperienceComponents get components => experience.components;
  ExperienceLayout get layout => experience.layout;
  ExperienceTypography get typography => experience.typography;

  BorderRadius get cardCorners => BorderRadius.circular(shape.radiusCard);
  BorderRadius get inputCorners => BorderRadius.circular(shape.radiusInput);

  /// A photo or a plate that lies inside a card, rounded less than the card is.
  BorderRadius get innerCorners =>
      BorderRadius.circular((shape.radiusCard * .7).clamp(0, 24));

  Border? get hairline => shape.borderWidth == 0
      ? null
      : Border.all(color: palette.border, width: shape.borderWidth);

  List<BoxShadow> get cardShadow => softShadow(shape.shadow);

  /// One soft shadow as deep as [strength], coloured by the page rather than grey.
  List<BoxShadow> softShadow(double strength, {double lift = 1}) =>
      strength == 0
          ? const []
          : [
              BoxShadow(
                color: (isDark ? Colors.black : palette.text)
                    .withValues(alpha: (isDark ? .55 : .16) * strength),
                blurRadius: 26 * lift,
                offset: Offset(0, 9 * lift),
              ),
            ];

  /// What a filled button is painted with: one colour, or the same colour with light across it.
  Gradient? get buttonGradient =>
      components.button == LookButton.gradient ? glow(palette.primary) : null;

  /// [base] with as much light falling across it as the theme's gradients have.
  LinearGradient glow(Color base) {
    final light = Color.lerp(
        base, isDark ? palette.accent : palette.success, .75 * shape.gradient)!;
    return LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: [base, light],
    );
  }

  /// The decoration of an ordinary card of this look.
  BoxDecoration get card => BoxDecoration(
        color: palette.surface,
        borderRadius: cardCorners,
        border: hairline,
        boxShadow: cardShadow,
      );

  @override
  LavkooLook copyWith({Experience? experience, Brightness? brightness}) =>
      LavkooLook(experience ?? this.experience, brightness ?? this.brightness);

  @override
  LavkooLook lerp(LavkooLook? other, double t) =>
      other == null || t < .5 ? this : other;

  @override
  bool operator ==(Object other) =>
      other is LavkooLook &&
      other.brightness == brightness &&
      other.experience == experience;

  @override
  int get hashCode => Object.hash(experience, brightness);
}

/// The look the app is wearing now, for the shared constants that are read without a context: the
/// brand palette and the text styles. Everything that has a context asks [LavkooLook.maybeOf].
abstract final class WornLook {
  static LavkooLook? _look;
  static String _language = 'en';

  static LavkooLook? get look => _look;

  static void wear(LavkooLook? look, {required String languageCode}) {
    _look = look;
    _language = languageCode;
  }

  static Color color(
          Color classic, Color Function(ExperiencePalette palette) role) =>
      _look == null ? classic : role(_look!.palette);

  /// The family words are set in: the look's for the language being read, or [classic].
  static String? family(String classic) =>
      _look == null ? classic : _look!.typography.family(_language);

  /// Montserrat has no Arabic letters; a name written in Arabic inside an English page takes them
  /// from Tajawal.
  static List<String>? get familyFallback =>
      _look == null ? null : const ['Tajawal'];
}
