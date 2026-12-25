import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/localization/app_localization.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The way an order was paid, in the customer's language where the app has the words, and as the server names it where it has none.
String paymentMethodWords(BuildContext context, String method) {
  final String? words = getTranslated(method, context);

  return words == null || words == method
      ? method.replaceAll('_', ' ').capitalize()
      : words;
}
