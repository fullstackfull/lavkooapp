import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_call_or_write.dart';

import 'theme_v2/worn.dart';

/// On an Arabic page an international number drawn as plain text ends with its plus: "966500000000+".
void main() {
  testWidgets('the telephone of the shop is drawn from the left',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(), const LavkooCallOrWrite(telephone: '+966500000000'),
        language: 'ar'));
    await tester.pump();

    final telephone = find.text('+966500000000');
    expect(Directionality.of(tester.element(telephone)), TextDirection.rtl);
    expect(tester.widget<Text>(telephone).textDirection, TextDirection.ltr);
  });

  test('every page that shows it leaves the drawing to that part', () {
    final reads = RegExp(r'companyPhone');
    final drawsItself = RegExp(r"(title:|subtitle:|Text\()[^,;]*companyPhone");
    final pages = [
      for (final file in Directory('lib/features')
          .listSync(recursive: true)
          .whereType<File>())
        if (file.path.endsWith('.dart') && !file.path.contains('/models/'))
          if (file.readAsStringSync() case final source
              when reads.hasMatch(source))
            (file.path, source)
    ];

    expect(pages.where((page) => page.$2.contains('LavkooCallOrWrite(')).length,
        greaterThanOrEqualTo(2));
    for (final (path, source) in pages) {
      expect(drawsItself.hasMatch(source), isFalse, reason: path);
    }
  });
}
