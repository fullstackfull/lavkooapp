import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/capability_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';

import '../the_apps_letters.dart';
import 'a_film_that_plays.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// The sections that came with the second and the third generation of the builder.
const Map<int, List<String>> _byGeneration = {2: _ofTheSecond, 3: _ofTheThird};
const List<String> _ofTheThird = [
  'blog_posts', 'brand_directory', 'campaign_takeover', 'compare_products', //
  'editorial_collection', 'floating_strip', 'identity_feature', 'identity_rail',
  'newsletter', 'offer_calendar',
  'quote', 'recently_viewed',
  'ticker', 'trending_searches', 'vendor_showcase',
];
const List<String> _ofTheSecond = [
  'brand_story', 'button_group', 'container', 'content_columns', //
  'content_tabs', 'countdown', 'divider', 'featured_product', 'image_gallery',
  'rich_text', 'routine', 'section_heading', 'shop_the_look', 'social_links',
  'video_banner',
];

/// The row that stands for a screen of the app is drawn by that screen, see `around_the_screens_test.dart`.
const String _aScreenItself = 'page_core';

/// Drawn on the cards of the products, see `the_card_of_a_product_test.dart`.
const String _onTheCards = 'product_signs';

/// A strip that comes after a while is waited for elsewhere.
const Map<String, dynamic> _atOnce = {'after_seconds': 0};

/// Every arrangement a type offers, one drawing each.
Iterable<Map<String, dynamic>> _arrangementsOf(String type) sync* {
  yield const {};
  for (final MapEntry(:key, value: field) in settingsOf(type).entries) {
    if (field['type'] != 'select' || key == 'image_fit') continue;
    for (final option in field['options'] as List) {
      if (option != field['default']) yield {key: option};
    }
  }
  if (settingsOf(type).containsKey('columns')) {
    yield const {'columns': 4, 'columns_mobile': 4};
  }
}

/// What no builder writes and an import or a hand may.
const List<Object?> _nonsense = [
  null, '', 'nonsense', -999999, 3.7, true, [], {}, [1, 'two', null], //
  {'a': 'b'}, 'https://', '%%%', '<div><p>open',
];

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AFilmThatPlays.install();
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  final types = (components['sections'] as Map<String, dynamic>).keys;

  test('they are the ones the server keeps for apps of this generation', () {
    for (final MapEntry(key: engine, value: newer) in _byGeneration.entries) {
      expect(
          types.where((type) =>
              type != _aScreenItself &&
              type != _onTheCards &&
              components['sections'][type]['engine'] == engine),
          unorderedEquals(newer));
      expect(ThemeCapabilities.components, containsAll(newer));
    }
    expect(components['sections'][_aScreenItself]['engine'], 3);
    expect(ThemeCapabilities.components,
        containsAll([_aScreenItself, _onTheCards]));
    expect(ThemeCapabilities.engineVersion, 3);
  });

  for (final type in _byGeneration.values.expand((types) => types)) {
    testWidgets('$type fits a small phone in both languages, by day and night',
        (tester) async {
      for (final settings in _arrangementsOf(type)) {
        for (final (language, brightness, letters) in const [
          ('ar', Brightness.light, 1.0),
          ('ar', Brightness.dark, 2.0),
          ('en', Brightness.light, 2.0),
          ('en', Brightness.dark, 1.0),
        ]) {
          final drawn = await draw(
              tester, aSection(type, settings: {..._atOnce, ...settings}),
              look: lookOf(const {}, brightness),
              language: language,
              textScale: letters);
          expect(tester.takeException(), isNull,
              reason: '$type $settings, $language, $brightness, $letters');
          expect(tester.getSize(find.byKey(theSection)).height, greaterThan(0),
              reason: '$type $settings draws nothing: ${drawn.first}');
        }
      }
      await leave(tester);
    });

    testWidgets('$type has room for both hands on a tablet', (tester) async {
      for (final settings in _arrangementsOf(type)) {
        await draw(tester, aSection(type, settings: settings),
            screen: const Size(900, 1200));
        expect(tester.takeException(), isNull, reason: '$type $settings');
      }
      await leave(tester);
    });
  }

  for (final type in types) {
    testWidgets('$type survives having nothing, and having nonsense',
        (tester) async {
      await draw(tester, aSection(type, isBare: true));
      expect(tester.takeException(), isNull, reason: '$type with nothing');

      for (final value in _nonsense) {
        final whole = aSection(type);
        final written = {
          for (final key in (whole['settings'] as Map).keys) '$key': value,
        };
        await draw(tester, {
          ...whole,
          'settings': written,
          'blocks': [
            for (final block in whole['blocks'] as List)
              {
                ...block as Map<String, dynamic>,
                'settings': {
                  for (final key in (block['settings'] as Map).keys)
                    '$key': value,
                },
              },
            value,
          ],
          if (whole['cards'] != null)
            'cards': [
              {
                for (final key in ((whole['cards'] as List).first as Map).keys)
                  '$key': value,
              },
            ],
        });
        expect(tester.takeException(), isNull, reason: '$type with $value');
      }
      await leave(tester);
    });
  }

  testWidgets('what a merchant wrote cannot bring in a page or a program',
      (tester) async {
    await draw(
        tester,
        aSection('rich_text', settings: {
          'content': '<p>Read me</p><script>alert(1)</script>'
              '<iframe src="https://elsewhere.test"></iframe>'
              '<video src="https://elsewhere.test/a.mp4"></video>'
              '<form><input value="card number"></form>'
              '<a href="javascript:alert(1)">a door</a>',
        }));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Read me', findRichText: true), findsOneWidget);
    expect(find.textContaining('alert', findRichText: true), findsNothing);
    expect(find.byType(EditableText), findsNothing);
    expect(AFilmThatPlays.only.told, isEmpty);
    await tester.tap(find.textContaining('a door', findRichText: true));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('a calendar of the whole width reaches both edges of a tablet',
      (tester) async {
    Future<double> widthOf(Map<String, dynamic> settings) async {
      await draw(tester, aSection('offer_calendar', settings: settings),
          screen: const Size(900, 1200));
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byType(SectionColumns)).width;
    }

    expect(await widthOf(const {}), lessThan(900));
    expect(await widthOf(const {'width': 'full'}), 900);
    await leave(tester);
  });

  testWidgets('a section waiting for its product shows no empty heading',
      (tester) async {
    await draw(tester, {
      ...aSection('featured_product'),
      'source': {'kind': 'none'},
    });
    expect(tester.getSize(find.byKey(theSection)).height, 0);
    await leave(tester);
  });

  testWidgets('a clock that ran out leaves, or says what it was asked to',
      (tester) async {
    const over = {'ends_on': '2020-01-01T00:00:00+03:00'};
    await draw(tester, aSection('countdown', settings: over));
    expect(tester.getSize(find.byKey(theSection)).height, 0);

    await draw(
        tester,
        aSection('countdown', settings: {
          ...over,
          'when_over': 'message',
          'over_text': 'Until next time',
        }));
    expect(find.text('Until next time'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a film stands still for who asked for less movement',
      (tester) async {
    const film = {'video': 'https://films.test/film.mp4'};
    final still = await draw(tester, aSection('video_banner', settings: film),
        isReduced: true);
    expect(still.last, 'films: ');
    final playing =
        await draw(tester, aSection('video_banner', settings: film));
    expect(playing.last, contains('play'));
    expect(playing.last, contains('loud 0.0'));
    await leave(tester);
  });
}
