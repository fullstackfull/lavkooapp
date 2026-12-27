import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// So many of a thing, in words that agree with the number: «منتجان», «3 منتجات», «12 منتجًا», «100 منتج». [noun] is the plural the words
/// are kept under (`items_one`, `items_two`, `items_few`, `items_many`, `items_hundred`), and [written] is how the number is shown where that
/// is not the number itself.
String countedWords(BuildContext context, num count, String noun,
    {String? written}) {
  final int whole = count.toInt();
  final int rest = whole % 100;
  final String form = switch (whole) {
    1 => 'one',
    2 => 'two',
    _ when rest >= 3 && rest <= 10 => 'few',
    _ when rest >= 11 => 'many',
    _ => 'hundred',
  };
  return getTranslated('${noun}_$form', context)!
      .replaceFirst('%s', written ?? '$whole');
}
