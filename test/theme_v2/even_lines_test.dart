import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

import '../the_apps_letters.dart';
import 'worn.dart';

void main() {
  setUpAll(readTheAppsLetters);

  const words = 'لم تطلب التنبيه عند توفر أي منتج بعد';
  const style = TextStyle(fontSize: 22, height: 1.4);

  RenderParagraph paragraph(WidgetTester tester, String words) =>
      tester.renderObject(find.descendant(
          of: find.text(words), matching: find.byType(RichText)));

  /// How wide each line is that is drawn of [words].
  List<double> linesOf(WidgetTester tester, String words) => [
        for (final box in paragraph(tester, words).getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: words.length),
            boxHeightStyle: BoxHeightStyle.max))
          box
      ]
          .fold(<double, double>{}, (lines, box) {
            lines[box.top] = (lines[box.top] ?? 0) + box.right - box.left;
            return lines;
          })
          .values
          .toList();

  for (final words in const [
    words,
    'لم تطلب التنبيه عند توفر أي منتج من LAVKOO بعد',
    'You have not asked to be told about any product yet',
  ]) {
    testWidgets('no word is left alone on the last line: $words',
        (tester) async {
      final language = words.startsWith('Y') ? 'en' : 'ar';

      Future<void> standing(Widget sentence) => tester.pumpWidget(
          wearing(lookOf(), Center(child: sentence), language: language));

      final text = Text(words, textAlign: TextAlign.center, style: style);
      await standing(text);
      final width =
          paragraph(tester, words).getMaxIntrinsicWidth(double.infinity) * .94;

      await standing(SizedBox(width: width, child: text));
      final left = linesOf(tester, words);
      expect(left, hasLength(2));
      expect(left.last, lessThan(left.first * .3));

      await standing(SizedBox(width: width, child: LavkooEvenLines(text)));
      final even = linesOf(tester, words);
      expect(even, hasLength(2));
      expect(even.reduce(math.min), greaterThan(even.reduce(math.max) * .6));
      expect(tester.getCenter(find.text(words)).dx,
          closeTo(tester.getCenter(find.byType(LavkooEvenLines)).dx, 1));
    });
  }

  testWidgets('a page that fills its height can ask how high it is',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(),
        const CustomScrollView(slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
                scene: LavkooScene.bell, title: words, note: '$words $words'),
          ),
        ]),
        language: 'ar',
        textScale: 1.6));
    expect(tester.takeException(), isNull);
    expect(find.text(words), findsOneWidget);
  });
}
