import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/widgets/launch_transition_widget.dart';

/// The opening hands over once the app is ready and it has been on the screen for its shortest time, counted by a timer of its own: a phone
/// that corrects its clock while the app opens neither cuts the opening short nor holds it.
void main() {
  Future<List<String>> openWith(WidgetTester tester) async {
    final List<String> told = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: LaunchTransitionWidget(onFinished: () => told.add('finished'))));

    return told;
  }

  testWidgets(
      'an app that is ready at once still shows the opening for its shortest time',
      (WidgetTester tester) async {
    final List<String> told = await openWith(tester);

    await tester.pump(const Duration(milliseconds: 599));
    await tester.pump(const Duration(milliseconds: 300));
    expect(told, isEmpty, reason: 'the handover had not begun at 599');

    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump();
    expect(told, <String>['finished']);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('and leaves no timer behind when it is taken away before that',
      (WidgetTester tester) async {
    await openWith(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
  });
}
