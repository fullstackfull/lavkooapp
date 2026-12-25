import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/splash/widgets/lavkoo_launch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';

import 'worn.dart';

/// The approved mark is drawn as approved: its own proportions, its own colour, never turned round.
void main() {
  Widget page(Widget child, String language) =>
      Provider<DynamicThemeController?>.value(
          value: null, child: wearing(lookOf(), child, language: language));

  for (final language in ['en', 'ar']) {
    for (final onDark in [false, true]) {
      testWidgets('in $language, on ${onDark ? 'dark' : 'pale'}',
          (tester) async {
        await tester.pumpWidget(page(
            Center(child: LavkooBrand(height: 40, onDark: onDark)), language));
        final mark = tester.widget<SvgPicture>(find.byType(SvgPicture));

        expect(mark.matchTextDirection, isFalse);
        expect(mark.colorFilter, isNull);
        expect((mark.bytesLoader as SvgAssetLoader).assetName,
            'assets/svg/lavkoo-logo-${onDark ? 'ivory' : 'green'}.svg');
        expect(mark.width! / mark.height!, closeTo(726.61 / 234.61, .001));
        expect(
            find.ancestor(
                of: find.byType(SvgPicture),
                matching: find.byType(ColorFiltered)),
            findsNothing);
      });
    }
  }

  testWidgets('the opening waits for the app, and goes once it is there',
      (tester) async {
    final told = <String>[];
    await tester.pumpWidget(page(
        LavkooLaunch(
            appReady: Future<void>.delayed(const Duration(seconds: 2)),
            onFinished: () => told.add('finished')),
        'ar'));

    await tester.pump(const Duration(milliseconds: 1900));
    expect(told, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 330));
    await tester.pump();
    expect(told, ['finished']);
  });

  testWidgets('the head of a page keeps its own logo under a classic theme',
      (tester) async {
    await tester.pumpWidget(
        wearing(null, const LavkooPageLogo(classic: Text('classic'))));

    expect(find.text('classic'), findsOneWidget);
    expect(find.byType(LavkooBrand), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('and the approved one for a ${brightness.name} look',
        (tester) async {
      await tester.pumpWidget(Provider<DynamicThemeController?>.value(
          value: null,
          child: wearing(lookOf(const {}, brightness),
              const LavkooPageLogo(classic: Text('classic')))));

      expect(find.text('classic'), findsNothing);
      expect(tester.widget<LavkooBrand>(find.byType(LavkooBrand)).onDark,
          brightness == Brightness.dark);
    });
  }
}
