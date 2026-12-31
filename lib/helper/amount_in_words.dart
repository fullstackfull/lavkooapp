import 'package:flutter/widgets.dart';

/// An amount of money as those who read a language write it: "1 234,50 €" in French and "1.234,50 €" in Italian, the mark after the figure
/// and never apart from it. Every other language of the shop writes "€1,234.50", with the mark on the side the server names.
///
/// It is about writing alone, and says what the server's class of the same name says. What is typed, sent or compared is not written here.
class AmountInWords {
  const AmountInWords._();

  /// The mark before the decimals and the one between the thousands, of the languages that do not write "1,234.50".
  static const Map<String, (String, String)> _marks =
      <String, (String, String)>{
    'fr': (',', '\u00A0'),
    'it': (',', '.'),
  };

  /// The language [context] is read in, or null above the app's own languages. It is looked up without a promise to be told of another one,
  /// so that an amount can be written before a page is built.
  static String? languageOf(BuildContext context) => context
      .findAncestorWidgetOfExactType<Localizations>()
      ?.locale
      .languageCode;

  static bool hasMarksOfItsOwn(String? language) =>
      _marks.containsKey(language);

  /// [figure], written as "1,234.50", in the marks of [language]. Its digits and the number of its decimals stay.
  static String figure(String figure, {required String? language}) {
    final (String, String)? marks = _marks[language];

    return marks == null
        ? figure
        : figure.replaceAllMapped(RegExp('[.,]'),
            (Match mark) => mark[0] == '.' ? marks.$1 : marks.$2);
  }

  /// [figure] beside its [mark] where [language] has a side of its own for it, else null.
  static String? besideItsMark(String figure,
          {required String mark, required String? language}) =>
      !hasMarksOfItsOwn(language)
          ? null
          : mark.isEmpty
              ? figure
              : '$figure\u00A0$mark';

  /// A part of a hundred: "12.5%", "12,5 %" in French, "12,5%" in Italian. [figure] is written as "12.5".
  static String percent(String figure, {required String? language}) =>
      '${AmountInWords.figure(figure, language: language)}${language == 'fr' ? '\u00A0' : ''}%';
}
