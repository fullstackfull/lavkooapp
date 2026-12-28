import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';

/// The page of an address that is being changed shows that address, not the first country of a list.
void main() {
  setUpAll(CountryCodeHelper.readNames);

  Future<void> show(WidgetTester tester, String country) =>
      tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: CodePickerWidget.named(
                  key: ValueKey(country), initialSelection: country))));

  testWidgets(
      'a country is named in the language of the page, however the address writes it',
      (tester) async {
    for (final written in ['Saudi Arabia', 'العربية السعودية', 'السعودية']) {
      await show(tester, written);
      expect(find.text('Saudi Arabia'), findsOneWidget, reason: written);
    }
  });

  testWidgets('a country no list knows is shown as it was written',
      (tester) async {
    await show(tester, 'KSA');
    expect(find.text('KSA'), findsOneWidget);
  });
}
