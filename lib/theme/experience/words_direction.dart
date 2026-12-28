import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// The way [words] are read. What a merchant writes is often in one language on a page of the other,
/// and a full stop set by the page's direction would land in front of the sentence it ends.
TextDirection directionOf(String words) =>
    Bidi.detectRtlDirectionality(words) ? TextDirection.rtl : TextDirection.ltr;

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
