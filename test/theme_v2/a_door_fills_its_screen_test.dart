import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

import 'worn.dart';

/// The page before the garden has no empty foot: a short form leaves its gate more of the screen, a long one scrolls under it.
void main() {
  const screen = Size(390, 844);

  Future<void> open(WidgetTester tester, double form) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wearing(
        lookOf(), Door(title: 'Come in', child: SizedBox(height: form))));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }

  Rect gate(WidgetTester tester) => tester.getRect(find.byType(GardenGate));
  Rect sheet(WidgetTester tester) => tester.getRect(find.byType(LavkooPane));

  testWidgets('a short form leaves the gate more of the screen',
      (tester) async {
    await open(tester, 300);
    expect(gate(tester).height, greaterThan(GardenGate.height));
    expect(sheet(tester).bottom, screen.height);
    expect(sheet(tester).top, lessThan(gate(tester).bottom));
  });

  testWidgets('a long one leaves it the least it needs and scrolls',
      (tester) async {
    await open(tester, 900);
    expect(gate(tester).height, GardenGate.height);
    expect(sheet(tester).bottom, greaterThan(screen.height));
    await tester.drag(find.byType(Door), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(sheet(tester).bottom, moreOrLessEquals(screen.height, epsilon: 1));
  });

  testWidgets('and what is touched on the sheet is touched, not the gate',
      (tester) async {
    var went = 0;
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wearing(
        lookOf(),
        Door(
            title: 'Come in',
            onBack: () => went += 10,
            child: DoorAsGuest(onTap: () => went++))));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.descendant(
        of: find.byType(DoorAsGuest), matching: find.byType(InkWell)));
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    expect(went, 11);
  });
}
