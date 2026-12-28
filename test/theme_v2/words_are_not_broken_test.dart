import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';

import '../the_apps_letters.dart';
import 'worn.dart';

const _style = TextStyle(fontSize: 20, height: 1.3);

void main() {
  setUpAll(readTheAppsLetters);

  Future<void> write(WidgetTester tester, String words, double width,
      {bool isInARow = false}) async {
    final text = SizedBox(
      width: width,
      child: LavkooWholeWords(Text(words, style: _style)),
    );
    await tester.pumpWidget(wearing(
      lookOf(),
      Align(
        alignment: Alignment.topLeft,
        child: isInARow
            ? IntrinsicHeight(
                child: Row(mainAxisSize: MainAxisSize.min, children: [text]))
            : text,
      ),
    ));
    expect(tester.takeException(), isNull);
  }

  RenderParagraph paragraph(WidgetTester tester) => tester.renderObject(
      find.descendant(of: find.byType(Text), matching: find.byType(RichText)));

  int linesOf(WidgetTester tester) =>
      (paragraph(tester).size.height / (20 * 1.3)).round();

  double sizeOf(WidgetTester tester) =>
      paragraph(tester).getTransformTo(null).entry(0, 0) * 20;

  testWidgets('a word that has no room steps down and stays whole',
      (tester) async {
    for (final isInARow in [false, true]) {
      await write(tester, 'Moisturising', 400, isInARow: isInARow);
      expect(sizeOf(tester), 20);
      final needs = paragraph(tester).getMinIntrinsicWidth(double.infinity);

      await write(tester, 'Moisturising', needs * .85, isInARow: isInARow);
      expect(linesOf(tester), 1);
      expect(sizeOf(tester), closeTo(17, .1));

      await write(tester, 'Moisturising cream', needs * .85,
          isInARow: isInARow);
      expect(linesOf(tester), 2);
      expect(tester.getSize(find.byType(LavkooWholeWords)).height,
          closeTo(2 * 26 * .85, .5));
    }
  });

  testWidgets('words that have room are drawn as they were written',
      (tester) async {
    await write(tester, 'Body care and hair care', 170);

    expect(sizeOf(tester), 20);
    expect(linesOf(tester), 2);
  });

  testWidgets('words with one line alone step down until they stand on it',
      (tester) async {
    Future<void> writeOnALine(double width) => tester.pumpWidget(wearing(
          lookOf(),
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const LavkooWholeWords(Text('Body care and hair care',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _style)),
            ),
          ),
        ));
    await writeOnALine(double.infinity);
    final needs = paragraph(tester).getMaxIntrinsicWidth(double.infinity);
    await writeOnALine(needs * .8);

    expect(sizeOf(tester), closeTo(16, .1));
    expect(paragraph(tester).didExceedMaxLines, isFalse);
  });

  testWidgets('a word far too long is broken before it is too small to read',
      (tester) async {
    await write(tester, 'Donaudampfschifffahrtsgesellschaft', 90);

    expect(sizeOf(tester), closeTo(14, .1));
    expect(linesOf(tester), greaterThan(1));
  });

  testWidgets('a row of names keeps just as much room as they are given',
      (tester) async {
    late double kept;
    await tester.pumpWidget(wearing(
      lookOf(),
      Builder(builder: (context) {
        kept = LavkooArch.highestOf(context, ['Moisturising'],
            style: _style, width: 100);
        return const SizedBox.shrink();
      }),
    ));
    await write(tester, 'Moisturising', 100);

    expect(kept,
        closeTo(tester.getSize(find.byType(LavkooWholeWords)).height, .5));
  });
}
