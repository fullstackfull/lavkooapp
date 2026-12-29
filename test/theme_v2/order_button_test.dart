import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';

import 'worn.dart';

/// The button says "added" when the server has said so, and asks it once.
void main() {
  late List<Completer<bool?>> orders;
  setUp(() => orders = []);

  Widget button({bool isReduced = false}) => wearing(
        lookOf(),
        Center(
          child: LavkooOrderButton(
            look: lookOf(),
            label: 'Add',
            doneLabel: 'Added',
            failedLabel: 'Again',
            onOrder: () {
              orders.add(Completer());
              return orders.last.future;
            },
          ),
        ),
        isReduced: isReduced,
      );

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  for (final isReduced in [false, true]) {
    testWidgets('no success before the answer (reduced motion: $isReduced)',
        (tester) async {
      await tester.pumpWidget(button(isReduced: isReduced));
      await tester.tap(find.byType(LavkooButton));
      await tester.pump(const Duration(seconds: 5));

      expect(find.text('Added'), findsNothing);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.byType(LavkooRings), findsOneWidget);

      orders.single.complete(true);
      await settle(tester);
      expect(find.text('Added'), findsOneWidget);

      await tester.pump(LavkooOrderButton.answerTime);
      await settle(tester);
      expect(find.text('Added'), findsNothing);
      expect(find.text('Add'), findsOneWidget);
    });
  }

  testWidgets('the request leaves with the tap and not after a movement',
      (tester) async {
    await tester.pumpWidget(button());
    await tester.tap(find.byType(LavkooButton));
    expect(orders, hasLength(1));
    orders.single.complete(null);
    await tester.pump(LavkooOrderButton.answerTime);
  });

  testWidgets('a second tap while the first is being answered asks nothing',
      (tester) async {
    await tester.pumpWidget(button());
    for (var tap = 0; tap < 4; tap++) {
      await tester.tap(find.byType(LavkooButton));
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(orders, hasLength(1));

    orders.single.complete(false);
    await settle(tester);
    expect(find.text('Again'), findsOneWidget);
    expect(find.text('Added'), findsNothing);

    await tester.tap(find.byType(LavkooButton));
    expect(orders, hasLength(2), reason: 'a failed order can be asked again');
    orders.last.complete(null);
    await settle(tester);
    expect(find.text('Added'), findsNothing,
        reason: 'nothing was asked, so nothing succeeded');
    await tester.pump(LavkooOrderButton.answerTime);
  });

  testWidgets('a page that is closed meanwhile is not written to',
      (tester) async {
    await tester.pumpWidget(button());
    await tester.tap(find.byType(LavkooButton));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    orders.single.complete(true);
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
  });
}
