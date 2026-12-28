import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A product is opened wherever its place on a page is touched, not at its photograph alone: who writes the name of a product beside a
/// photograph makes it a way to the product as well.
void main() {
  test('every place that tells of a product leads to it', () {
    final telling = [
      for (final file in Directory('lib/features').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync() case final code
              when code.contains('ProductWords('))
            (file.path, code),
    ];
    expect(telling.length, greaterThan(9));

    // The products seen lately are one button as a whole, that puts them into the comparison.
    const isAButtonItself = 'lib/features/compare/widgets/lately_seen.dart';
    expect(
        [
          for (final (path, code) in telling)
            if (path != isAButtonItself && !code.contains('WayToProduct(')) path
        ],
        isEmpty);
  });
}
