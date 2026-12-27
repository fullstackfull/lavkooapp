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

  static Map<String, dynamic> _shopNames = const {};

  /// Reads the names the shop knows the countries by: the picker writes each in the country's own language, and the shop did not know
  /// Saudi Arabia by the one it writes, so that the region and the city of an address were left out of it.
  static Future<void> readShopNames() async {
    if (_shopNames.isEmpty) {
      _shopNames = jsonDecode(await rootBundle
              .loadString('packages/country_code_picker/src/i18n/en.json'))
          as Map<String, dynamic>;
    }
  }

  /// The shop's name of a country the picker wrote; any other text is left as it is.
  static String shopNameOf(String written) {
    for (final country in codes) {
      if (country['name'] == written) {
        return _shopNames[country['code']] as String? ?? written;
      }
    }
    return written;
  }
}
