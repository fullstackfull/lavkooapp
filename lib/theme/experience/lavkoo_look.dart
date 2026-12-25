import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

/// The look a page is drawn in, carried by its [ThemeData].
///
/// The app has one look, LAVKOO Signature Glass. A page whose theme carries none is drawn in it as
/// the app holds it, in the light or the dark of that page.
@immutable
class LavkooLook extends ThemeExtension<LavkooLook> {
  const LavkooLook(this.experience, this.brightness);

  final Experience experience;
  final Brightness brightness;

  static LavkooLook of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LavkooLook>() ??
        LavkooLook(Experience.signature, theme.brightness);
  }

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

  /// This look as one section of a page asks for it: in light or dark colours whatever the page
  /// wears, or on the brand's own colour. What a section does not ask for is as the page has it.
  LavkooLook forSection({String? scheme, String? glass, String? imageRatio}) {
    final own = experience.forSection(glass: glass, imageRatio: imageRatio);
    return switch (scheme) {
      'light' => LavkooLook(own, Brightness.light),
      'dark' => LavkooLook(own, Brightness.dark),
      'brand' => LavkooLook(
          own.onBrand,
          isDarkColor(own.light.primary) ? Brightness.dark : Brightness.light,
        ),
      _ => LavkooLook(own, brightness),
    };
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
/// brand palette and the text styles. Everything that has a context asks [LavkooLook.of].
abstract final class WornLook {
  static LavkooLook _look = LavkooLook(Experience.signature, Brightness.light);
  static String _language = 'en';

  static LavkooLook get look => _look;

  static void wear(LavkooLook look, {required String languageCode}) {
    _look = look;
    _language = languageCode;
  }

  static ExperiencePalette get palette => _look.palette;

  /// The family words are set in, in the language being read. Null is the phone's own.
  static String? get family => _look.typography.family(_language);

  /// Montserrat has no Arabic letters; a name written in Arabic inside an English page takes them
  /// from Tajawal.
  static const List<String> familyFallback = ['Tajawal'];
}
