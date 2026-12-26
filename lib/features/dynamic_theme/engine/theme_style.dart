import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The colours and the corners a section is drawn with, read from the look its page stands in.
///
/// Provided through an InheritedWidget so a renderer can read them without threading them through
/// every constructor, and so a rebuild after a publish repaints everything below it.
class ThemeStyle extends InheritedWidget {
  const ThemeStyle({
    super.key,
    required this.fallback,
    required super.child,
  });

  /// The theme of the page, which carries the look.
  final ThemeData fallback;

  static ThemeStyle of(BuildContext context) {
    final style = context.dependOnInheritedWidgetOfExactType<ThemeStyle>();
    if (style != null) return style;

    // A renderer used outside a themed page still has to draw. Falling back to the ambient theme
    // keeps that legal instead of making the widget unusable in isolation — which is also what
    // makes these renderers testable on their own.
    return ThemeStyle(
      fallback: Theme.of(context),
      child: const SizedBox.shrink(),
    );
  }

  /// The look the section stands in, whose palette is of the light or the dark on screen.
  LavkooLook get look =>
      fallback.extension<LavkooLook>() ??
      LavkooLook(Experience.signature, fallback.brightness);

  Color get primary => look.palette.primary;
  Color get accent => look.palette.accent;
  Color get surface => look.palette.surface;
  Color get textPrimary => look.palette.text;
  Color get mutedText => look.palette.mutedText;
  Color get border => look.palette.border;
  double get radius => look.shape.radiusCard;

  /// A banner is a card of the page, or, in a look whose banners go from edge to edge, a picture
  /// with square corners.
  double get bannerRadius => look.components.bannerIsSoft ? radius : 0;

  /// A colour from a token or a section setting, or null when there isn't one.
  ///
  /// Accepts `#RGB`, `#RRGGBB` and `#AARRGGBB`, with or without the hash — all four reach here
  /// from a builder field that lets a merchant type freely.
  Color? color(String? value) {
    if (value == null) return null;

    var hex = value.trim().replaceAll('#', '').toUpperCase();
    if (hex.isEmpty) return null;

    if (hex.length == 3) {
      hex = hex.split('').map((char) => '$char$char').join();
    }
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length != 8) return null;

    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? null : Color(parsed);
  }

  /// Letters that can be read on [ground]: the look's own where they can, else dark or white ones.
  Color inkOn(Color ground) => [
        textPrimary,
        look.palette.onPrimary,
        const Color(0xFF14221B),
        Colors.white,
      ].firstWhere((ink) => contrastOf(ink, ground) >= 4.5,
          orElse: () => isDarkColor(ground) ? Colors.white : Colors.black);

  @override
  bool updateShouldNotify(ThemeStyle oldWidget) => oldWidget.fallback != fallback;
}

/// How high a row that scrolls sideways is: [fixed] for its picture and its margins, and [letters] for its words, which grow with the size
/// of the letters the customer reads in.
double rowHeight(BuildContext context,
        {required double fixed, required double letters}) =>
    fixed + letters * MediaQuery.textScalerOf(context).scale(14) / 14;
