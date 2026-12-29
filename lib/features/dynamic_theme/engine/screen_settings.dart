import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Measures of a section as they are meant for the screen it is on.
///
/// A merchant writes `columns` and `height` for the wide page and may write another for phones and
/// for tablets. The server lays the narrower one over the first and leaves both in the payload, so
/// the app can tell a number that was meant for it from one that was meant for a wide page.
extension ScreenSettings on ThemeSettings {
  static const double _tablet = 600;

  /// The number written for a screen like this one, or null where only the wide page has one. The
  /// app then keeps the proportions it draws a phone's page in.
  int? forScreen(BuildContext context, String key) {
    final kind =
        MediaQuery.sizeOf(context).width < _tablet ? 'mobile' : 'tablet';
    final written = integer('${key}_$kind', -1);
    return written < 0 ? null : written;
  }

  /// The number under [key] once a merchant moved it from [untouched], which is where the builder
  /// starts it.
  int? moved(String key, {required int untouched}) {
    final written = integer(key, untouched);
    return written == untouched ? null : written;
  }
}

/// The side of a section its words and its buttons stand at.
enum SectionSide {
  start(CrossAxisAlignment.start, WrapAlignment.start, TextAlign.start,
      AlignmentDirectional.centerStart),
  center(CrossAxisAlignment.center, WrapAlignment.center, TextAlign.center,
      AlignmentDirectional.center),
  end(CrossAxisAlignment.end, WrapAlignment.end, TextAlign.end,
      AlignmentDirectional.centerEnd);

  const SectionSide(this.cross, this.wrap, this.text, this.place);

  final CrossAxisAlignment cross;
  final WrapAlignment wrap;
  final TextAlign text;
  final AlignmentDirectional place;

  /// The same side for words that are read the other way than the page they stand on.
  TextAlign linesIn(BuildContext context) => switch (this) {
        start => beginningOf(context),
        center => TextAlign.center,
        end => endOf(context),
      };

  static SectionSide of(ThemeSettings settings) =>
      values
          .where((side) => side.name == settings.string('alignment'))
          .firstOrNull ??
      start;
}
