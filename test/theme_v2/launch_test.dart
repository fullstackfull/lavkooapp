import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/screens/splash_screen.dart';
import 'package:syriapharmacy/features/splash/widgets/lavkoo_launch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';

import 'worn.dart';

void main() {
  testWidgets('the logo is shown while the settings are awaited, and stays',
      (tester) async {
    await tester.pumpWidget(wearing(lookOf(), const SplashWidget()));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 9));

    expect(find.byType(LavkooBrand), findsOneWidget);
    for (final fade in tester.widgetList<FadeTransition>(find.ancestor(
        of: find.byType(LavkooBrand), matching: find.byType(FadeTransition)))) {
      expect(fade.opacity.value, 1);
    }
  });

  testWidgets('the opening goes once the page is ready, not before',
      (tester) async {
    final ready = Completer<void>();
    var isGone = false;
    await tester.pumpWidget(wearing(
      lookOf(),
      LavkooLaunch(appReady: ready.future, onFinished: () => isGone = true),
    ));
    await tester.pump(const Duration(seconds: 5));
    expect(isGone, isFalse);

    ready.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(isGone, isTrue);
  });
}
