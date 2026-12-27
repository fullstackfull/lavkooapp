import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/more/widgets/html_about_us_widget.dart';

import 'app_screen_harness.dart';

/// What the app says about the shop around the merchant's own words is said in the language of the reader.
void main() {
  testWidgets('no Arabic is left on the page of an English reader',
      (tester) async {
    await ScreenHarness.open(
      tester,
      screen: const Scaffold(
          body: SingleChildScrollView(
              child: HtmlAboutUsWidget(
                  htmlString: '<p>A shop for care.</p>', title: 'About'))),
    );

    final written = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? '')
        .toList();
    expect(written, contains('Our mission'));
    expect(written.where((words) => words.contains(RegExp('[\u0600-\u06FF]'))),
        isEmpty);
  });
}
