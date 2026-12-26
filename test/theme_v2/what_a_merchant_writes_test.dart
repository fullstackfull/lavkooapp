import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// What a merchant wrote is drawn as it was written, and nothing is drawn where nothing was.
void main() {
  setUpAll(() async {
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  bool isDrawn(Map<String, dynamic> section) {
    final read = ThemeSectionSchema.fromJson(section);
    return ThemeEngine.renderers
        .firstWhere((renderer) => renderer.types.contains(read.type))
        .canRender(read);
  }

  group('a sentence somebody said', () {
    test('needs both the words and the name', () {
      for (final empty in const ['words', 'name']) {
        expect(isDrawn(aSection('quote', settings: {empty: ' '})), isFalse,
            reason: empty);
      }
      expect(isDrawn(aSection('quote', settings: {'role': '', 'image': null})),
          isTrue);
    });

    testWidgets('is read on the colour it stands on', (tester) async {
      for (final (colour, ink) in const [
        ('#053522', Colors.white),
        ('#F3D9DC', Color(0xFF14221B)),
      ]) {
        await draw(
            tester,
            aSection('quote',
                settings: {'words': 'Said', 'band_color': colour}));
        final said = tester.widget<Text>(find.text('Said')).style!.color!;
        expect(said.computeLuminance() > .5, ink.computeLuminance() > .5,
            reason: colour);
      }
      await leave(tester);
    });
  });

  testWidgets('a phrase that was written has no number of searches',
      (tester) async {
    await draw(tester, {
      ...aSection('trending_searches', settings: {'style': 'ranked'}),
      'settings': {
        ...aSection('trending_searches',
            settings: {'style': 'ranked'})['settings'] as Map<String, dynamic>,
        'terms': [
          {
            'term': 'Gifts',
            'action': {'type': 'url', 'url': 'https://shop.test/gifts'},
          },
          {'term': 'serum', 'searches': 41},
        ],
      },
    });
    expect(find.text('Gifts'), findsOneWidget);
    expect(find.text('41'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    await leave(tester);
  });

  group('what may be searched for', () {
    const written = {
      'search': {
        'examples': 'سيروم\nعطر\nهدية',
        'examples_en': 'Serum\nPerfume',
      }
    };

    Widget field(LavkooLook look, String language, {bool isReduced = false}) =>
        wearing(
            look,
            SearchExamples(
                usual: 'Search', builder: (context, words) => Text(words)),
            language: language,
            isReduced: isReduced);

    testWidgets('takes turns in the language of the reader', (tester) async {
      await tester.pumpWidget(field(lookOf(written), 'en'));
      expect(find.text('Serum'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Perfume'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Serum'), findsOneWidget);

      await tester.pumpWidget(field(lookOf(written), 'ar'));
      await tester.pumpAndSettle(const Duration(milliseconds: 1));
      expect(find.text('سيروم'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('stands still for whoever asked for less movement',
        (tester) async {
      await tester.pumpWidget(field(lookOf(written), 'en', isReduced: true));
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('Serum'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('is what it always was where nothing was written',
        (tester) async {
      await tester.pumpWidget(field(lookOf(), 'en'));
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('Search'), findsOneWidget);
      await leave(tester);
    });

    test('is plain, short and not too many', () {
      final kept = experienceOf({
        'search': {
          'examples':
              [for (var at = 0; at < 12; at++) ' $at ${'x' * 90} '].join('\n'),
        }
      }).search.examplesIn('ar');
      expect(kept, hasLength(8));
      expect(kept.first, hasLength(60));
    });
  });
}
