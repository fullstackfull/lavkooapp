import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/find_among.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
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

  testWidgets('a long text folds after the lines its merchant said',
      (tester) async {
    Map<String, dynamic> text(String words, int lines) =>
        aSection('rich_text', settings: {
          'content': '<p>$words</p>',
          'fold_after': lines,
          'button_text': '',
          'link': ''
        });
    final long = List.filled(120, 'word').join(' ');
    double height() =>
        tester.getSize(find.byType(SingleChildScrollView).last).height;

    await draw(tester, text(long, 0));
    expect(find.byType(TextButton), findsNothing);
    await draw(tester, text('short', 3));
    await tester.pumpAndSettle();
    expect(find.byType(TextButton), findsNothing);

    await draw(tester, text(long, 3));
    await tester.pumpAndSettle();
    final folded = height();
    expect(tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(48));
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(height(), greaterThan(folded * 2));
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(height(), folded);
    await leave(tester);
  });

  testWidgets('the figures of the app are only what was typed', (tester) async {
    await draw(
        tester,
        aSection('app_download',
            settings: {'store_score': '', 'downloads': ''}));
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    await draw(
        tester,
        aSection('app_download',
            settings: {'store_score': '4.8', 'downloads': '10,000'}));
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('10,000'), findsOneWidget);
    await leave(tester);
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

  group('the calendar of offers', () {
    testWidgets('says by itself what is on and what is coming, soonest first',
        (tester) async {
      await draw(tester, aSection('offer_calendar'),
          screen: const Size(900, 1600));
      expect(find.text('On now'), findsOneWidget);
      expect(find.text('Until 4 March 2090'), findsOneWidget);
      expect(find.text('Starts on 6 May 2089'), findsOneWidget);
      expect(find.text('This offer is over'), findsNothing);
      expect(tester.getTopLeft(find.text('The title 1')).dx,
          lessThan(tester.getTopLeft(find.text('The title 3')).dx));
      await leave(tester);
    });

    testWidgets('keeps what is over where the merchant asked for it',
        (tester) async {
      await draw(
          tester, aSection('offer_calendar', settings: {'show_over': true}),
          screen: const Size(900, 1600));
      expect(find.text('This offer is over'), findsOneWidget);
      expect(find.byType(ThemeButton), findsNWidgets(2),
          reason: 'what is over leads nowhere');
      await leave(tester);
    });

    test('is not there when every offer is over', () {
      final section = aSection('offer_calendar');
      final blocks = section['blocks'] as List;
      section['blocks'] = [blocks[1]];
      expect(isDrawn(section), isFalse);
      (section['settings'] as Map)['show_over'] = true;
      expect(isDrawn(section), isTrue);
    });
  });

  group('the questions', () {
    Map<String, dynamic> asked(Map<String, dynamic> settings) {
      final section = aSection('faq', settings: settings);
      for (final (index, words) in [
        ('Delivery', 'When does it arrive?', 'In the morning'),
        ('Perfumes', 'هل العِطرُ أصلي؟', 'Yes'),
        ('Perfumes', 'May I try one?', 'A small one'),
      ].indexed) {
        ((section['blocks'] as List)[index] as Map)['settings'] = {
          'subject': words.$1,
          'question': words.$2,
          'answer': words.$3,
        };
      }
      return section;
    }

    testWidgets('are narrowed to one subject, and to some words',
        (tester) async {
      await draw(tester, asked({'with_search': true}),
          screen: const Size(500, 1600));
      final field = find.byType(TextField);
      expect(find.byType(ExpansionTile), findsNWidgets(3));

      await tester.tap(find.widgetWithText(ChoicePill, 'Perfumes'));
      await tester.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsNWidgets(2));
      expect(find.text('When does it arrive?'), findsNothing);

      await tester.enterText(field, 'العطر اصلي');
      await tester.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsOneWidget);

      await tester.enterText(field, 'small');
      await tester.pumpAndSettle();
      expect(find.text('May I try one?'), findsOneWidget,
          reason: 'an answer has the words as well');

      await tester.enterText(field, 'morning');
      await tester.pumpAndSettle();
      expect(find.text('No question has these words'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoicePill, 'All'));
      await tester.pumpAndSettle();
      expect(find.text('When does it arrive?'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('are as they were where nothing sorts them', (tester) async {
      await draw(tester, aSection('faq'), screen: const Size(500, 1600));
      expect(find.byType(ChoicePill), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(ExpansionTile), findsNWidgets(3));
      await leave(tester);
    });
  });

  testWidgets('the picture chosen for a phone comes first there and alone',
      (tester) async {
    final section = aSection('banner_mosaic');
    ((section['cards'] as List)[2] as Map)['first_on_phone'] = true;
    Offset placeOf(int at) => tester.getTopLeft(find.text('The title $at'));

    await draw(tester, section, screen: const Size(390, 1600));
    expect(placeOf(3).dy, lessThan(placeOf(1).dy));
    await draw(tester, section, screen: const Size(900, 1600));
    expect(placeOf(3).dy, greaterThanOrEqualTo(placeOf(1).dy));
    await leave(tester);
  });

  testWidgets('words below a picture are written in the ink of the page',
      (tester) async {
    Color? ink() => tester.widget<Text>(find.text('The title 1')).style?.color;

    await draw(tester, aSection('banner_mosaic'),
        screen: const Size(390, 1600));
    final over = ink();
    await draw(
        tester, aSection('banner_mosaic', settings: {'words_place': 'below'}),
        screen: const Size(390, 1600));
    expect(over, const Color(0xFFFFFFFF));
    expect(ink(), experienceOf().light.text);
    await leave(tester);
  });

  group('what goes on by itself', () {
    final withAButton = lookOf({
      'motion': {'pause_button': true}
    });
    Finder button() => find.byIcon(Icons.pause_rounded);

    testWidgets('has a button only where the theme asks for one',
        (tester) async {
      for (final (look, isReduced, count) in [
        (lookOf(), false, 0),
        (withAButton, false, 1),
        (withAButton, true, 0),
      ]) {
        for (final type in const ['hero_banner', 'product_slider']) {
          await draw(tester, aSection(type, settings: {'autoplay': true}),
              look: look, isReduced: isReduced, screen: const Size(390, 900));
          expect(button(), findsNWidgets(count), reason: '$type $isReduced');
        }
      }
      final still = aSection('hero_banner', settings: {'autoplay': false});
      for (final card in (still['cards'] as List).cast<Map>()) {
        card['images'] = [card['image']];
      }
      await draw(tester, still, look: withAButton);
      expect(button(), findsNothing, reason: 'nothing moves');
      await leave(tester);
    });

    testWidgets('stands still once it was stopped, and goes on again',
        (tester) async {
      await draw(tester, aSection('hero_banner', settings: {'interval': 3000}),
          look: withAButton, screen: const Size(390, 900));
      expect(find.bySemanticsLabel('Stop the movement'), findsOneWidget);
      expect(
          tester.getSize(
              find.ancestor(of: button(), matching: find.byType(InkWell))),
          const Size.square(44));
      await tester.tap(button());
      await tester.pump(const Duration(seconds: 1));
      for (var second = 0; second < 8; second++) {
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('The title 1'), findsOneWidget);
      }
      await tester.tap(find.bySemanticsLabel('Let it move again'));
      for (var half = 0; half < 10; half++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.text('The title 1'), findsNothing);
      await leave(tester);
    });
  });

  testWidgets('a slide leads to a second place where one was given',
      (tester) async {
    final section = aSection('hero_banner');
    final slide = (section['cards'] as List).first as Map;
    slide['second_button_text'] = 'Our brands';
    slide['second_action'] = {'type': 'url', 'url': 'https://shop.test/brands'};
    await draw(tester, section);
    expect(find.text('Our brands'), findsOneWidget);
    slide.remove('second_action');
    await draw(tester, section);
    expect(find.text('Our brands'), findsNothing);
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
