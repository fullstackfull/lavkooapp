import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';

import '../the_apps_letters.dart';

/// The price before a discount is crossed out through its middle, on every line it takes, and is still read as the text it is.
void main() {
  setUpAll(readTheAppsLetters);

  const color = Color(0xFF6B6B6B);
  const range = '1,250.00 SAR - 1,980.00 SAR';

  /// Where the lines through [text] are, from its own corner.
  Future<List<(Offset, Offset)>> linesThrough(WidgetTester tester, String text,
      {required double width, int? maxLines}) async {
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: Align(
            alignment: Alignment.topLeft,
            child: CrossedOutText(text,
                maxLines: maxLines,
                overflow: maxLines == null ? null : TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: 'Montserrat', fontSize: 14, color: color)),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text(text), findsOneWidget);

    final lines = <(Offset, Offset)>[];
    expect(
        find.byType(CrossedOutText),
        paints
          ..everything((method, arguments) {
            if (method == #drawLine) {
              expect((arguments[2] as Paint).color, isSameColorAs(color));
              lines.add((arguments[0] as Offset, arguments[1] as Offset));
            }
            return true;
          }));

    return lines;
  }

  testWidgets('one line, through its middle and no wider than its letters',
      (tester) async {
    final lines = await linesThrough(tester, '275.00 AED', width: 300);
    final size = tester.getSize(find.text('275.00 AED'));

    expect(lines, isNotEmpty);
    for (final (from, to) in lines) {
      expect(from.dy, to.dy);
      expect(from.dy, closeTo(size.height / 2, 1));
      expect(from.dx, greaterThanOrEqualTo(0));
      expect(to.dx, lessThanOrEqualTo(size.width + .5));
    }
  });

  testWidgets('a range too long for one line is crossed out on both',
      (tester) async {
    final lines = await linesThrough(tester, range, width: 140);
    final height = tester.getSize(find.text(range)).height;
    final heights = {for (final (from, _) in lines) from.dy.round()}.toList()
      ..sort();

    expect(heights, hasLength(2));
    expect(heights.first, closeTo(height / 4, 1.5));
    expect(heights.last, closeTo(height * 3 / 4, 1.5));
  });

  testWidgets('a price cut short is crossed out as far as it is written',
      (tester) async {
    final lines = await linesThrough(tester, range, width: 90, maxLines: 1);

    expect({for (final (from, _) in lines) from.dy}, hasLength(1));
    for (final (_, to) in lines) {
      expect(to.dx, lessThanOrEqualTo(90.5));
    }
  });

  test('no price is crossed out by the letters themselves any more', () {
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect([
      for (final source in sources)
        if (source.readAsStringSync().contains('TextDecoration.lineThrough'))
          source.path
    ], isEmpty);
  });
}
