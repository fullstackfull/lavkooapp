import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/auth/widgets/code_picker_widget.dart';

/// The page of an address that is being changed shows that address, not the first country of a list.
void main() {
  Future<void> show(WidgetTester tester, String country) =>
      tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: CodePickerWidget(
                  key: ValueKey(country),
                  fromCountryList: true,
                  initialSelection: country,
                  showCountryOnly: true,
                  showFlagMain: false,
                  showOnlyCountryWhenClosed: true))));

  testWidgets('a country is shown as it was written', (tester) async {
    await show(tester, 'Saudi Arabia');
    expect(find.text('Saudi Arabia'), findsOneWidget);

    await show(tester, 'العربية السعودية');
    expect(find.text('العربية السعودية'), findsOneWidget);
  });
}
