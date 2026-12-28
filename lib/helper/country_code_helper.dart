import 'dart:convert';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CountryCodeHelper{


  static String? getCountryCode(String? number) {
    String? countryCode = '';
    try{
      countryCode = codes.firstWhere((item) =>
          number!.contains('${item['dial_code']}'))['dial_code'];
    }catch(error){
      debugPrint('country error: $error');
    }
    return countryCode;
  }

  static String extractPhoneNumber(String countryCode, String phoneNumber) {
    return phoneNumber.replaceAll(countryCode, '');
  }

  static final Map<String, Map<String, List<String>>> _names = {};
  static const String _shops = 'en';

  /// Reads what the countries are called: by the shop, which knows them in English, and by the customer. The picker writes each in the
  /// country's own language, and the shop did not know Saudi Arabia by the one it writes, so that the region and the city of an address
  /// were left out of it.
  static Future<void> readNames() async {
    for (final language in const [_shops, 'ar']) {
      _names[language] ??= _namesIn(await rootBundle.loadString(
          'packages/country_code_picker/src/i18n/$language.json'));
    }
  }

  /// The names by the two letters of their country. A few countries have several, the usual one first.
  static Map<String, List<String>> _namesIn(String written) => {
        for (final MapEntry(key: code, value: names)
            in (jsonDecode(written) as Map<String, dynamic>).entries)
          code: names is List ? names.cast<String>() : [names as String],
      };

  /// The two letters of a country by themselves or by a name it is known by; null for any other text.
  static String? codeOf(String written) {
    for (final country in codes) {
      final code = country['code']!;
      if (code == written ||
          country['name'] == written ||
          _names.values
              .any((names) => names[code]?.contains(written) ?? false)) {
        return code;
      }
    }
    return null;
  }

  /// The shop's name of a country the picker wrote; any other text is left as it is.
  static String shopNameOf(String written) => _nameIn(_shops, written);

  /// The country in the language the page is read in, however the address writes it.
  static String nameOf(BuildContext context, String written) =>
      _nameIn(Localizations.localeOf(context).languageCode, written);

  static String _nameIn(String language, String written) =>
      _names[language]?[codeOf(written)]?.first ?? written;
}
