import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/glass_budget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';

import 'worn.dart';

/// Blur is spent on as many panes as the theme allows and never on a phone that cannot pay for it.
void main() {
  setUp(() => GlassBudget.debugDeviceIsWeak = false);
  tearDown(() => GlassBudget.debugDeviceIsWeak = null);

  Widget panes(Map<String, dynamic> glass, {int count = 3, bool dark = false}) {
    final look = lookOf(<String, dynamic>{'glass': glass},
        dark ? Brightness.dark : Brightness.light);
    return wearing(
      look,
      Column(children: [
        for (var i = 0; i < count; i++)
          LavkooGlass(
              look: look,
              place: GlassPlace.header,
              child: SizedBox(height: 40, child: Text('$i'))),
      ]),
    );
  }

  List<bool> live(WidgetTester tester) => tester
      .widgetList<BackdropFilter>(find.byType(BackdropFilter))
      .map((pane) => pane.enabled)
      .toList();

  double bodyOf(WidgetTester tester, int index) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<GlassPainter>()
      .elementAt(index)
      .body
      .a;

  testWidgets('only the first panes blur, and the rest are milkier instead',
      (tester) async {
    await tester.pumpWidget(panes({'max_live_layers': 2}));
    await tester.pump();

    expect(live(tester), [true, true, false]);
    expect(bodyOf(tester, 2), greaterThan(bodyOf(tester, 0)));
  });

  testWidgets('a pane that leaves gives its blur to the next', (tester) async {
    final keys = List.generate(2, (_) => GlobalKey());
    final look = lookOf({
      'glass': {'max_live_layers': 1}
    });
    Widget page(List<int> shown) => wearing(
          look,
          Column(children: [
            for (final i in shown)
              LavkooGlass(
                  key: keys[i],
                  look: look,
                  place: GlassPlace.header,
                  child: const SizedBox(height: 40)),
          ]),
        );

    await tester.pumpWidget(page([0, 1]));
    await tester.pump();
    expect(live(tester), [true, false]);

    await tester.pumpWidget(page([1]));
    await tester.pump();
    await tester.pump();
    expect(live(tester), [true]);
  });

  testWidgets('a weak phone, high contrast and a solid theme blur nothing',
      (tester) async {
    GlassBudget.debugDeviceIsWeak = true;
    await tester.pumpWidget(panes({}));
    await tester.pump();
    expect(live(tester), everyElement(isFalse));

    GlassBudget.debugDeviceIsWeak = false;
    await tester.pumpWidget(panes({'enabled': false}));
    await tester.pump();
    expect(live(tester), everyElement(isFalse));
    expect(bodyOf(tester, 0), 1, reason: 'solid is solid');

    await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(highContrast: true),
        child: Builder(builder: (context) {
          final look = lookOf();
          return Theme(
            data: ThemeData(extensions: [look]),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: LavkooGlass(
                  look: look,
                  place: GlassPlace.header,
                  child: const SizedBox(height: 40, width: 40)),
            ),
          );
        })));
    await tester.pump();
    expect(live(tester), everyElement(isFalse));
    expect(bodyOf(tester, 0), 1);
  });

  test('one slow run of frames is a page opening, two are the phone', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    GlassBudget.debugDeviceIsWeak = null;
    final slow = List.filled(60, const Duration(milliseconds: 30));
    final quick = List.filled(60, const Duration(milliseconds: 6));

    final budget = GlassBudget()
      ..judge(slow)
      ..judge(quick)
      ..judge(slow);
    final before = budget.isDeviceWeak;
    budget.judge(slow);

    expect(budget.isDeviceWeak, isTrue);
    expect(before, Platform.numberOfProcessors < 4);
  });
}
