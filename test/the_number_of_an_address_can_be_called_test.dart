import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/phone_verification_helper.dart';

/// A customer writes their number as they dial it at home, with a zero before it. The shop and the courier call it with the code of the
/// country, after which that zero has no place.
///
///   flutter test test/the_number_of_an_address_can_be_called_test.dart
void main() {
  for (final (code, written, kept) in const [
    ('+966', '0501234567', '+966501234567'),
    ('+966', '501234567', '+966501234567'),
    ('+964', '07701234567', '+9647701234567'),
    ('+963', '0933123456', '+963933123456'),
    ('+965', ' 51234567 ', '+96551234567'),
    ('+39', '333 123 4567', '+393331234567'),
    ('+33', '0612345678', '+33612345678'),
    ('+33', '756789012', '+33756789012'),
  ]) {
    test('$code and "$written" is $kept', () {
      expect(PhoneVerificationHelper.numberToCall(code, written), kept);
    });
  }

  test('the zero of an Italian number at home is a part of it', () {
    expect(PhoneVerificationHelper.numberToCall('+39', '0612345678'),
        '+390612345678');
  });

  test('what is no number of the country stays as it was written', () {
    expect(PhoneVerificationHelper.numberToCall('+964', '51'), '+96451');
    expect(
        PhoneVerificationHelper.numberToCall(null, '0501234567'), '0501234567');
  });
}
