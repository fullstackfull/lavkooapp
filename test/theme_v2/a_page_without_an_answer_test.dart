import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

import '../app_screen_harness.dart';
import 'worn.dart';

/// A page the shop does not answer does not go on waiting, and does not say that there is nothing.
void main() {
  tearDown(ShopsAnswer.came);

  testWidgets('what is on its way is lit only while an answer may still come',
      (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(), const LavkooBones(child: LavkooBone(width: 90, height: 90))));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    ShopsAnswer.trouble.value = 'no_internet_connection';
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    ShopsAnswer.came();
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('a shop that cannot be reached has not nothing', (tester) async {
    await tester.pumpWidget(wearing(
        lookOf(), const LavkooIfReached(child: Text('No product found'))));
    expect(find.text('No product found'), findsOneWidget);

    ShopsAnswer.trouble.value = 'no_internet_connection';
    await tester.pump();
    expect(find.text('No product found'), findsNothing);
    expect(tester.widget<LavkooStill>(find.byType(LavkooStill)).scene,
        LavkooScene.candleOut);

    ShopsAnswer.came();
    await tester.pump();
    expect(find.text('No product found'), findsOneWidget);
  });

  testWidgets('the page asks once more and tells that it is asking',
      (tester) async {
    final answer = Completer<void>();
    var asked = 0;
    await tester.pumpWidget(wearing(
      lookOf(),
      InheritedGoRouter(
        goRouter: GoRouter(routes: [
          GoRoute(path: '/', builder: (_, __) => const SizedBox()),
        ]),
        child: LavkooNoAnswer(onRetry: () {
          asked++;
          return answer.future;
        }),
      ),
    ));
    expect(find.text(words('en', 'RETRY')), findsNothing);

    ShopsAnswer.trouble.value = 'no_internet_connection';
    await tester.pump();
    expect(find.text(words('en', 'no_internet_connection')), findsOneWidget);

    await tester.tap(find.text(words('en', 'RETRY')));
    await tester.pump();
    expect(asked, 1);
    expect(find.byType(LavkooRings), findsOneWidget);
    expect(find.text(words('en', 'RETRY')), findsNothing);

    answer.complete();
    await tester.pump();
    expect(find.text(words('en', 'RETRY')), findsOneWidget);
  });
}
