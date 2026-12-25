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
    this.turnedIn,
  });

  factory PictureFraming.of(ThemeSectionSchema section, ThemeCard card) =>
      PictureFraming.chosen([card.settings, section.settings]);

  /// What the first of [chosen] that says so asks for.
  factory PictureFraming.chosen(List<ThemeSettings> chosen) => PictureFraming(
        fit: chosen.map(_fitOf).nonNulls.firstOrNull ?? BoxFit.cover,
        alignment:
            chosen.map(_pointOf).nonNulls.firstOrNull ?? Alignment.center,
        turnedIn: chosen.map(_turnOf).nonNulls.firstOrNull,
      );

  final BoxFit fit;

  /// Measured from the left of the photo itself, whichever way the page is read.
  final Alignment alignment;

  /// The direction of reading in which the photo is turned round, left for right, so that its empty
  /// side stays under the words. Null for a photo that is never turned.
  final TextDirection? turnedIn;

  bool isTurned(BuildContext context) =>
      turnedIn != null && turnedIn == Directionality.of(context);

  /// [photo] turned round where it is to be; never what lies over it.
  Widget turn(BuildContext context, Widget photo) =>
      isTurned(context) ? Transform.flip(flipX: true, child: photo) : photo;

  static final RegExp _point = RegExp(r'^(\d{1,3}),(\d{1,3})$');

  static BoxFit? _fitOf(ThemeSettings settings) =>
      switch (settings.string('image_fit')) {
        'cover' => BoxFit.cover,
        'contain' => BoxFit.contain,
        _ => null,
      };

  static TextDirection? _turnOf(ThemeSettings settings) =>
      switch (settings.string('mirror')) {
        'in_left_to_right' => TextDirection.ltr,
        'in_right_to_left' => TextDirection.rtl,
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
      other.alignment == alignment &&
      other.turnedIn == turnedIn;

  @override
  int get hashCode => Object.hash(fit, alignment, turnedIn);
}
