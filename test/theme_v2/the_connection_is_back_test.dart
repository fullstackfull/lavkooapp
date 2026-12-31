import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/part_that_failed.dart';
import 'package:syriapharmacy/helper/connection.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';

import '../app_screen_harness.dart';
import 'worn.dart';

void main() {
  late StreamController<List<ConnectivityResult>> phone;
  late List<bool> said;

  setUp(() {
    phone = StreamController<List<ConnectivityResult>>(sync: true);
    said = <bool>[];
    Connection.follow(onChange: said.add, changes: phone.stream);
  });
  tearDown(() async {
    await Connection.stop();
    ShopsAnswer.came();
    HowFresh.shownSince.value = null;
  });

  test('only none is no connection', () {
    expect(Connection.among([ConnectivityResult.vpn]), isTrue);
    expect(Connection.among([ConnectivityResult.other]), isTrue);
    expect(Connection.among([ConnectivityResult.ethernet]), isTrue);
    expect(Connection.among([ConnectivityResult.none]), isFalse);
    expect(Connection.among([]), isFalse);
  });

  test('a change is said once, and the first word is no change', () {
    phone.add([ConnectivityResult.wifi]);
    phone.add([ConnectivityResult.mobile]);
    expect(said, isEmpty);
    phone.add([ConnectivityResult.none]);
    phone.add([ConnectivityResult.none]);
    phone.add([ConnectivityResult.vpn]);
    expect(said, [false, true]);
  });

  testWidgets('a page that stands without its answer asks again by itself',
      (tester) async {
    var asked = 0;
    await tester.pumpWidget(
        wearing(lookOf(), LavkooNoAnswer(onRetry: () async => asked++)));

    phone.add([ConnectivityResult.none]);
    phone.add([ConnectivityResult.wifi]);
    await tester.pump();
    expect(asked, 0, reason: 'it had its answer');

    phone.add([ConnectivityResult.none]);
    ShopsAnswer.trouble.value = 'no_internet_connection';
    await tester.pump();
    phone.add([ConnectivityResult.wifi]);
    await tester.pump();
    expect(asked, 1);
  });

  testWidgets('a page that would have to be opened anew is left as it is',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(),
        const Column(children: [
          TextField(key: Key('written')),
          Expanded(child: LavkooNoAnswer()),
        ])));
    await tester.enterText(find.byKey(const Key('written')), 'my address');
    ShopsAnswer.trouble.value = 'no_internet_connection';
    phone.add([ConnectivityResult.none]);
    phone.add([ConnectivityResult.wifi]);
    await tester.pump();
    expect(find.text('my address'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('a part that could not be drawn', () {
    late ErrorWidgetBuilder before;
    setUp(() => before = ErrorWidget.builder);

    testWidgets('says so with a way to try again, and leaves the rest',
        (tester) async {
      ErrorWidget.builder = (_) => const PartThatFailed();
      var isBroken = true;
      await tester.pumpWidget(wearing(
          lookOf(),
          ListView(children: [
            const Text('above'),
            Builder(
                builder: (_) =>
                    isBroken ? throw StateError('x') : const Text('mended')),
            const Text('below'),
          ])));
      expect(tester.takeException(), isStateError);
      ErrorWidget.builder = before;

      expect(find.text('above'), findsOneWidget);
      expect(find.text('below'), findsOneWidget);
      expect(find.text(words('en', 'this_part_did_not_open')), findsOneWidget);

      isBroken = false;
      await tester.tap(find.text(words('en', 'try_again')));
      await tester.pump();
      expect(find.text('mended'), findsOneWidget);
    });

    testWidgets('takes no place where an icon stood', (tester) async {
      await tester.pumpWidget(wearing(
          lookOf(),
          const Row(children: [
            SizedBox(width: 24, height: 24, child: PartThatFailed()),
            Text('beside'),
          ])));
      expect(tester.takeException(), isNull);
      expect(find.text('beside'), findsOneWidget);
      expect(find.text(words('en', 'try_again')).hitTestable(), findsNothing);
    });

    testWidgets('fits in a row and in a scrolling list of either way',
        (tester) async {
      await tester.pumpWidget(wearing(
          lookOf(),
          const Column(children: [
            Row(children: [PartThatFailed(), Text('beside')]),
            SizedBox(
                height: 200,
                child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child:
                        Row(children: [PartThatFailed(), PartThatFailed()]))),
          ])));
      expect(tester.takeException(), isNull);
    });
  });
}
