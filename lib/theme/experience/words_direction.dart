import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// The way [words] are read. What a merchant writes is often in one language on a page of the other,
/// and a full stop set by the page's direction would land in front of the sentence it ends.
TextDirection directionOf(String words, {bool isHtml = false}) =>
    Bidi.detectRtlDirectionality(words, isHtml: isHtml)
        ? TextDirection.rtl
        : TextDirection.ltr;

/// The side where the lines of a page begin, for words that are read the other way.
TextAlign beginningOf(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? TextAlign.right
        : TextAlign.left;

/// The side across from it.
TextAlign endOf(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? TextAlign.left
        : TextAlign.right;

/// Several names in one line, with the comma of the language the page is read in.
String oneAfterAnother(BuildContext context, Iterable<String> names) =>
    names.join(Directionality.of(context) == TextDirection.rtl ? '، ' : ', ');

/// [words] as they are read by themselves, inside a line that may be read the other way: «50 ml» in an Arabic one, a name in brackets.
String keptApart(String words) => '\u2068$words\u2069';

/// The number of an order as its sign and its figures belong together, also in an Arabic line.
String numbered(BuildContext context, Object? number) =>
    Directionality.of(context) == TextDirection.rtl
        ? keptApart('#$number')
        : '#$number';

/// An amount inside a sentence: read by itself, and never torn between its currency and its figure.
String inOnePiece(String amount) => keptApart(amount.replaceAll(' ', '\u00A0'));
