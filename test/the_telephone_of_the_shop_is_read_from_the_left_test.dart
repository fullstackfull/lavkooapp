import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// On an Arabic page an international number drawn as plain text ends with its plus: "966500000000+".
void main() {
  test('the telephone of the shop is drawn from the left on every page', () {
    final drawn =
        RegExp(r"(title|subtitle|Text\()\s*:?\s*'?([^,]*companyPhone[^,]*)");
    final pages = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    final found = [
      for (final page in pages)
        for (final match in drawn.allMatches(page.readAsStringSync()))
          (page.path, match[2]!)
    ];

    expect(found, hasLength(greaterThanOrEqualTo(2)));
    for (final (page, words) in found) {
      expect(words, contains(r'\u2066'), reason: page);
    }
  });
}
