import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What a currency is called in the reader's language. The shop gives its name in one language only, which stands where we have no other.
String currencyName(BuildContext context, CurrencyList currency) {
  final key = 'currency_${currency.code?.toLowerCase()}';
  final name = getTranslated(key, context);
  return name == null || name == key ? currency.name ?? '' : name;
}
