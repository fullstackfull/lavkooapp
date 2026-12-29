import 'package:flutter/foundation.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

class PhoneVerificationHelper {

  static String getValidPhoneNumber(String number, {bool withCountryCode = false}) {
    bool isValid = false;
    String phone = "";

    try{
      PhoneNumber phoneNumber = PhoneNumber.parse(number);
      isValid = phoneNumber.isValid(type: PhoneNumberType.mobile);
      if(isValid){
        phone =  withCountryCode ? "+${phoneNumber.countryCode}${phoneNumber.nsn}" : phoneNumber.nsn.toString();
        if (kDebugMode) {
          print("Phone Number : $phone");
        }
      }
    }catch(e) {
      if (kDebugMode) {
        print(e.toString());
      }
    }
    return phone;
  }

  /// The number as it can be called from anywhere: the code of the country, then the number without the zero that is dialled before it at home
  /// and that the customer writes with it. What is no number of that country stays as it was written.
  static String numberToCall(String? dialCode, String number) {
    final written = '${dialCode ?? ''}${number.trim()}';
    final known = getValidPhoneNumber(written, withCountryCode: true);

    return known.isEmpty ? written : known;
  }
}
