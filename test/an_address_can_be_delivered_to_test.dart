import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/main.dart' show navigatorKey;

/// The courier rings the number of the address. One that cannot be rung is said before the address is kept, not after the parcel has left.
void main() {
  testWidgets('a number no phone answers is refused, and a mobile is taken',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()));

    String? said(String? code, String number) =>
        ValidateCheck.validatePhoneNoText(number, code, 'phone_is_required');

    expect(said('+966', ''), isNotNull);
    expect(said('+966', '12'), isNotNull);
    expect(said('+966', '512345678'), isNull);
    expect(said('+965', '51234567'), isNull);
    expect(said('+20', '1012345678'), isNull);
    expect(said('+963', '944123456'), isNull);
    expect(said('+39', '3331234567'), isNull);
    expect(said('+39', '33312'), isNotNull);
    expect(said('+33', '612345678'), isNull);
    expect(said('+33', '0756789012'), isNull);
    expect(said('+33', '61234'), isNotNull);
  });
}
