import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';

/// How a banner's photo fills its place, and the part of it that is kept in sight when it is cut.
///
/// The card chooses, then its section. What neither chose, or what cannot be read, is a photo that
/// fills its place from its middle.
@immutable
class PictureFraming {
  const PictureFraming({
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  factory PictureFraming.of(ThemeSectionSchema section, ThemeCard card) =>
      PictureFraming.chosen([card.settings, section.settings]);

  /// What the first of [chosen] that says so asks for.
  factory PictureFraming.chosen(List<ThemeSettings> chosen) => PictureFraming(
        fit: chosen.map(_fitOf).nonNulls.firstOrNull ?? BoxFit.cover,
        alignment:
            chosen.map(_pointOf).nonNulls.firstOrNull ?? Alignment.center,
      );

  final BoxFit fit;

  /// Measured from the left of the photo itself, whichever way the page is read.
  final Alignment alignment;

  static final RegExp _point = RegExp(r'^(\d{1,3}),(\d{1,3})$');

  static BoxFit? _fitOf(ThemeSettings settings) =>
      switch (settings.string('image_fit')) {
        'cover' => BoxFit.cover,
        'contain' => BoxFit.contain,
        _ => null,
      };

  static Alignment? _pointOf(ThemeSettings settings) {
    final written = _point.firstMatch(settings.string('focal_point') ?? '');
    if (written == null) return null;

    final fromLeft = int.parse(written[1]!);
    final fromTop = int.parse(written[2]!);
    return fromLeft > 100 || fromTop > 100
        ? null
        : Alignment(fromLeft / 50 - 1, fromTop / 50 - 1);
  }

  @override
  bool operator ==(Object other) =>
      other is PictureFraming &&
      other.fit == fit &&
      other.alignment == alignment;

  @override
  int get hashCode => Object.hash(fit, alignment);
}
