import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_steps_aside.dart';

import '../the_apps_theme.dart';

/// The chat button over the home page: it lies on nothing that is read or pressed.
void main() {
  Future<ScrollController> open(WidgetTester tester, Widget under,
      {VoidCallback? onChat}) async {
    final ScrollController page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: theAppsTheme(),
      home: Scaffold(
        floatingActionButton: LavkooStepsAside(
          page: page,
          child: FloatingActionButton(
              onPressed: onChat ?? () {}, child: const Icon(Icons.chat)),
        ),
        body: ListView(controller: page, children: <Widget>[
          const SizedBox(height: 500),
          SizedBox(height: 400, width: double.infinity, child: under),
          const SizedBox(height: 900),
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));

    return page;
  }

  bool isThere(WidgetTester tester) =>
      tester
          .widget<AnimatedOpacity>(find.ancestor(
              of: find.byType(FloatingActionButton),
              matching: find.byType(AnimatedOpacity)))
          .opacity ==
      1;

  Future<void> rest(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final (String what, Widget under) in <(String, Widget)>[
    (
      'a button that buys',
      Center(
          child: SizedBox.expand(
              child: ElevatedButton(
                  onPressed: () {}, child: const SizedBox.shrink())))
    ),
    (
      'words',
      Text(List<String>.filled(400, 'words').join(' '),
          textAlign: TextAlign.justify)
    ),
  ]) {
    testWidgets('it is away from $what, and a touch there reaches the page',
        (WidgetTester tester) async {
      int chats = 0;
      final ScrollController page =
          await open(tester, under, onChat: () => chats++);
      expect(isThere(tester), isFalse);

      await tester.tapAt(tester.getCenter(find.byType(FloatingActionButton)));
      expect(chats, 0);

      page.jumpTo(700);
      await tester.pump();
      expect(isThere(tester), isFalse, reason: 'the page only just stopped');
      await rest(tester);
      expect(isThere(tester), isTrue);

      await tester.tap(find.byType(FloatingActionButton));
      expect(chats, 1);

      page.jumpTo(0);
      await tester.pump();
      expect(isThere(tester), isFalse);
      await rest(tester);
      expect(isThere(tester), isFalse);
    });
  }

  testWidgets('it leaves when the page brings a shelf after it came to rest',
      (WidgetTester tester) async {
    final ValueNotifier<bool> hasArrived = ValueNotifier<bool>(false);
    addTearDown(hasArrived.dispose);
    await open(
        tester,
        ValueListenableBuilder<bool>(
            valueListenable: hasArrived,
            builder: (_, bool isHere, __) => isHere
                ? ElevatedButton(onPressed: () {}, child: const Text('Buy'))
                : const SizedBox.expand()));
    expect(isThere(tester), isTrue);

    hasArrived.value = true;
    await rest(tester);
    expect(isThere(tester), isFalse);
  });
}
