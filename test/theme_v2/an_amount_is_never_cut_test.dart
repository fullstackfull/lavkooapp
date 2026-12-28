import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';

import '../the_apps_letters.dart';
import 'worn.dart';

const _short = 'SAR 72.00';
const _long = 'SYP 113,575.00';

void main() {
  setUpAll(readTheAppsLetters);

  RenderParagraph paragraphOf(WidgetTester tester, Type kind) =>
      tester.renderObject(find.descendant(
          of: find.byType(kind), matching: find.byType(RichText)));

  double shareOf(WidgetTester tester, Type kind) =>
      paragraphOf(tester, kind).getTransformTo(null).entry(0, 0);

  Future<void> draw(WidgetTester tester, Widget thing,
      {required double width, String language = 'en'}) async {
    await tester.pumpWidget(wearing(
      lookOf(),
      Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: thing)),
      language: language,
    ));
    expect(tester.takeException(), isNull);
  }

  testWidgets('an amount steps down until all of it is read', (tester) async {
    for (final width in [200.0, 130.0, 96.0]) {
      await draw(tester, const LavkooMoney(_long, size: 21), width: width);

      expect(paragraphOf(tester, LavkooMoney).didExceedMaxLines, isFalse,
          reason: '$width');
      expect(tester.getSize(find.byType(LavkooMoney)).width,
          lessThanOrEqualTo(width));
    }
    expect(shareOf(tester, LavkooMoney), lessThan(.8));
  });

  testWidgets('so does the price that no longer holds', (tester) async {
    await draw(tester, const LavkooFormerPrice('SYP 1,206,500.00'), width: 80);

    expect(paragraphOf(tester, LavkooFormerPrice).didExceedMaxLines, isFalse);
  });

  group('the button of a price', () {
    var touched = 0;

    Widget priced(String amount, {String? former}) => LavkooPrice(
          amount,
          size: 21,
          former: former,
          button: LavkooRoundGlass(
              icon: Icons.add_rounded, label: 'Add', onTap: () => touched++),
        );

    setUp(() => touched = 0);

    for (final (language, isAtRight) in [('en', true), ('ar', false)]) {
      testWidgets(
          'stands at the end of the line where the amount has room: '
          '$language', (tester) async {
        await draw(tester, priced(_short, former: 'SAR 90.00'),
            width: 170, language: language);

        final button = tester.getRect(find.byType(LavkooRoundGlass));
        final amount = tester.getRect(find.byType(LavkooMoney));
        expect(button.top, lessThan(amount.bottom));
        expect(isAtRight ? button.right : 170 - button.left, 170);
        expect(isAtRight ? amount.left : 170 - amount.right, 0);
        expect(shareOf(tester, LavkooMoney), 1);

        await tester.tap(find.byType(LavkooRoundGlass));
        expect(touched, 1);
      });

      testWidgets(
          'leaves a long amount the whole line and stands under it: '
          '$language', (tester) async {
        await draw(tester, priced(_long, former: 'SYP 206,500.00'),
            width: 170, language: language);

        final button = tester.getRect(find.byType(LavkooRoundGlass));
        final amount = tester.getRect(find.byType(LavkooMoney));
        final former = tester.getRect(find.byType(LavkooFormerPrice));
        expect(shareOf(tester, LavkooMoney), 1);
        expect(button.top, greaterThanOrEqualTo(amount.bottom));
        expect(former.top, closeTo(button.top, 1));
        expect(former.overlaps(button), isFalse);
        expect(isAtRight ? button.right : 170 - button.left, 170);

        await tester.tap(find.byType(LavkooRoundGlass));
        expect(touched, 1);
      });
    }

    testWidgets('is counted in the height a row of things asks for',
        (tester) async {
      await draw(
        tester,
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final amount in [_short, _long])
              Expanded(
                  child: Column(children: [priced(amount), const Spacer()])),
          ]),
        ),
        width: 340,
      );

      final long = tester.getRect(find.byType(LavkooPrice).last);
      expect(tester.getSize(find.byType(IntrinsicHeight)).height, long.height);
      expect(long.height, greaterThan(60));
    });
  });
}
