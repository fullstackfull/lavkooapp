import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/capability_registry.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';

import '../the_apps_letters.dart';
import 'a_film_that_plays.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';

/// Every setting the server publishes for a type of section is moved, one at a time, and the
/// section is drawn before and after. Either something a customer sees, hears or can tap is no
/// longer the same, or the setting stands in `test/fixtures/website_only_settings.json` with the
/// reason why it says nothing to an app. A setting can be neither forgotten nor excused in vain.
final Map<String, dynamic> excused = json.decode(
        File('test/fixtures/website_only_settings.json').readAsStringSync())
    as Map<String, dynamic>;

/// What the server has answered before a section reaches the app: it chooses which products,
/// brands, banners or reviews are sent, and the app shows what came.
const Set<String> _chosenByTheServer = {'resource', 'source', 'banner'};
const Set<(String, String)> _answeredByTheServer = {
  ('store_banner', 'banner_type'),
  ('store_banner', 'limit'),
  ('testimonials', 'limit'),
  ('testimonials', 'min_rating'),
  ('stat', 'source'),
  ('tab', 'source'),
  ('category_showcase', 'view_all'),
  ('blog_posts', 'limit'),
  ('trending_searches', 'limit'),
  // It is sent the moments themselves, and what they are called.
  ('calendar_offer', 'starts_on'),
  ('calendar_offer', 'ends_on'),
  ('trending_searches', 'days'),
  ('brand_story', 'subject_from'),
  ('brand_showcase', 'subject_from'),
  ('category_showcase', 'subject_from'),
  ('product_slider', 'subject_from'),
  ('trending_searches', 'terms_from'),
  // The people and their lists are sent, each with the card they are drawn on.
  ('identity_rail', 'of_type'),
  ('identity_rail', 'shows'),
  ('identity_rail', 'order'),
  ('identity_rail', 'card'),
  ('identity_rail', 'limit'),
  ('identity_feature', 'limit'),
  // They reach the app among the terms of their section.
  ('phrase', 'text'),
  ('phrase', 'link'),
};

/// What `the_beauty_sections_test.dart` proves: one only shows after days, the other only in where
/// a press leads.
const Set<(String, String)> _seenElsewhere = {
  ('floating_strip', 'closed_for_days'),
  ('editorial_collection', 'link'),
  // `around_the_screens_test.dart` has the row that stands for a screen.
  ('page_core', 'columns'),
  ('page_core', 'page_heading'),
};

/// Drawn on the cards of the products it was written for, not in its place on a page:
/// `the_card_of_a_product_test.dart` has all it says.
const String _onTheCards = 'product_signs';

/// Choices that are what stands there already: the look of the tests has a hero of its own, and a
/// picture fills its place until somebody asks otherwise.
const Set<(String, String)> _asItStands = {
  ('hero_style', 'stage'),
  ('image_fit', 'cover'),
  // A section begins at the start; `the_areas_of_a_container_test.dart` has an area in one that
  // does not.
  ('alignment', 'start'),
  // The pages of this test are read from the left; `the_beauty_sections_test.dart` has both.
  ('mirror', 'in_right_to_left'),
};

/// What must stand beside a setting for it to have a say, on the website as here.
const Map<String, Map<String, dynamic>> _beside = {
  'video_banner.autoplay': _aFilm,
  'video_banner.loop': _aFilm,
  'product_slider.interval': {'autoplay': true, 'style': 'rail'},
  'product_slider.columns': _aGrid,
  'category_showcase.columns': _aGrid,
  'brand_showcase.columns': _aGrid,
  'featured_deal.columns': _aGrid,
  'clearance_sale.columns': _aGrid,
  'product_tabs.columns': _aGrid,
  'category_grid.columns': {'style': 'tiles'},
  'interest_tiles.arrangement': {'style': 'circles'},
  'category_grid.row_colors': {'style': 'rows'},
  'category_grid.row_columns': {'style': 'rows'},
  // Without a link and a word of its own there is no button under the questions.
  'faq.link': {'button_text': ''},
  'store_banner.columns': {'layout': 'grid'},
  'store_banner.gap': {'layout': 'grid'},
  'promotional_banner.rotate_ms': {'style': 'swipe'},
  'banner_mosaic.rotate_ms': {'display': 'swipe'},
  'countdown.over_text': {
    'ends_on': '2020-01-01T00:00:00+03:00',
    'when_over': 'message',
  },
  'countdown.when_over': {'ends_on': '2020-01-01T00:00:00+03:00'},
  'campaign_takeover.when_over': {'ends_on': '2020-01-01T00:00:00+03:00'},
  'campaign_takeover.overlay': {'style': 'glass'},
  'floating_strip.ends_on': {'ends_on': '2020-01-01T00:00:00+03:00'},
  'offer_calendar.sort_by': {'show_over': true},
  'editorial_collection.columns': {'layout': 'wide'},
  'recently_viewed.columns': _aGrid,
  'vendor_showcase.columns': _aGrid,
  'identity_rail.columns': _aGrid,
};

/// Where a clock runs, no two moments are painted alike.
const Set<String> _hasClock = {
  'flash_deal',
  'deal_of_the_day',
  'countdown',
  'shipping_cutoff',
  'campaign_takeover',
};

/// The same for a setting of a thing in a section.
const Map<String, Map<String, dynamic>> _besideInBlock = {
  'usp.icon': {'image': ''},
  // A band without a name is called by its two ends.
  'price_band.min': {'label': ''},
  'price_band.max': {'label': ''},
};

/// And of the section around the thing.
const Map<String, Map<String, dynamic>> _around = {
  // Only the arrangements whose words stand over the picture shade it, as on the website.
  'slide': {'hero_style': 'immersive'},
};
const Map<String, dynamic> _aFilm = {'video': 'https://films.test/film.mp4'};
const Map<String, dynamic> _aGrid = {'style': 'grid'};

/// What a customer presses to see all of a section.
const Map<String, String> _pressed = {
  'faq': 'Question 1',
  'stories': 'The title 1',
};

List<dynamic> _moved(String key, Map<String, dynamic> field) =>
    switch (field['type']) {
      'select' => [
          for (final option in field['options'] as List)
            if (option != field['default'] &&
                !_asItStands.contains((key, option)))
              option,
        ],
      'boolean' => [!(field['default'] as bool)],
      'number' => [
          for (final end in [field['min'], field['max']])
            if (end != null && end != field['default']) end,
        ],
      'link' || 'video' when key == 'video' => ['https://films.test/film.mp4'],
      'link' => [''],
      'image' => ['https://pictures.test/another.png'],
      'color' => ['#7A1F1F'],
      'focal' => ['80,20'],
      'datetime' => ['2041-01-01T00:00:00+03:00'],
      'richtext' => ['<p>Something else.</p>'],
      _ => switch (key) {
          'cutoff' => [''],
          'value' => ['77'],
          _ => ['Another word'],
        },
    };

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AFilmThatPlays.install();
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  const moments = [
    Duration.zero,
    Duration(milliseconds: 150),
    Duration(milliseconds: 1000),
    Duration(milliseconds: 4700),
    Duration(milliseconds: 9000),
  ];

  /// Whether [after] is drawn in any way unlike [before], which [drawn] remembers.
  Future<bool> differs(WidgetTester tester, Map<String, dynamic> before,
      Map<String, dynamic> after, Size screen,
      {Map<String, List<String>>? drawn}) async {
    Future<List<String>> show(Map<String, dynamic> section) =>
        draw(tester, section,
            screen: screen, at: moments, pressed: _pressed[section['type']]);

    final known = '$screen ${json.encode(before)}';
    final one = drawn?[known] ?? await show(before);
    drawn?[known] = one;
    if (!listEquals(one, await show(after))) return true;
    if (_hasClock.contains(before['type'])) return false;

    // What has neither words nor widgets of its own is told by its colours.
    final painted = await pixelsOf(tester, screen);
    await show(before);
    return !listEquals(painted, await pixelsOf(tester, screen));
  }

  Future<List<String>> ignored(
    WidgetTester tester,
    String owner,
    Map<String, dynamic> fields,
    Map<String, dynamic> beside,
    Map<String, dynamic> Function(Map<String, dynamic> own) section,
  ) async {
    final without = <String>[];
    final drawn = <String, List<String>>{};
    for (final MapEntry(:key, value: field) in fields.entries) {
      if (_chosenByTheServer.contains(field['type']) ||
          _answeredByTheServer.contains((owner, key)) ||
          _seenElsewhere.contains((owner, key))) {
        continue;
      }
      final company =
          Map<String, dynamic>.from((beside['$owner.$key'] as Map?) ?? {});
      final isMeasure = field['responsive'] == true;
      for (final value in _moved(key, field as Map<String, dynamic>)) {
        final own = {
          ...company,
          key: value,
          if (isMeasure) '${key}_mobile': value,
        };
        // What only has a place beside something else has it where there is room for both.
        final isSeen = await differs(
                tester, section(company), section(own), const Size(360, 1600),
                drawn: drawn) ||
            await differs(
                tester, section(company), section(own), const Size(900, 1600),
                drawn: drawn);
        final error = tester.takeException();
        expect(error, isNull, reason: '$owner, $key: $value');
        final isNumber = field['type'] == 'number';
        if (!isSeen && !isNumber) {
          // Of a choice, one answer may say nothing where the others do.
          without.add(field['type'] == 'select' ? '$key=$value' : key);
        }
        if (isSeen && isNumber) break;
        if (!isSeen && isNumber && value == field['max']) without.add(key);
      }
    }
    await leave(tester);
    return without;
  }

  for (final type in (components['sections'].keys as Iterable<String>)
      .where((type) => type != _onTheCards)) {
    testWidgets('$type draws what its merchant set', (tester) async {
      // Where a clock runs, a second may pass between the two.
      var isSteady = false;
      for (var time = 0; time < 3 && !isSteady; time++) {
        isSteady = !await differs(
            tester, aSection(type), aSection(type), const Size(360, 1600));
      }
      expect(isSteady, isTrue, reason: 'what nobody moved is drawn as it was');

      final found = {
        type: await ignored(tester, type, settingsOf(type), _beside,
            (own) => aSection(type, settings: own)),
        for (final block in blocksOf(type))
          block: await ignored(
              tester,
              block,
              settingsOfBlock(block),
              _besideInBlock,
              (own) => aSection(type,
                  settings: _around[block] ?? const {},
                  ofBlock: own,
                  ofKind: block)),
      }..removeWhere((owner, settings) => settings.isEmpty);

      expect(
          found,
          <String, dynamic>{
            for (final owner in [type, ...blocksOf(type)])
              if (excused[owner] case final Map reasons)
                owner: [
                  for (final setting in reasons.keys)
                    // What every section carries has a test of its own.
                    if (!settingsOfEverySection
                        .containsKey('$setting'.split('=').first))
                      setting,
                ],
          }..removeWhere((owner, settings) => settings.isEmpty));
    });
  }

  test('of the look itself, what the server keeps for the website', () {
    expect((excused['look'] as Map).keys.toSet(), {
      for (final MapEntry(key: group, value: names)
          in ExperienceContract.webOnly.entries)
        for (final name in names) '$group.$name',
    });
  });

  test('a type is excused for a setting it has', () {
    for (final MapEntry(key: owner, value: reasons) in excused.entries) {
      if (owner == 'look') continue;
      final fields = <String, dynamic>{
        ...settingsOfEverySection,
        ...?components['sections'][owner]?['settings'],
        ...?components['blocks'][owner],
      };
      for (final MapEntry(:key, :value) in (reasons as Map).entries) {
        expect(fields.keys, contains('$key'.split('=').first), reason: owner);
        expect('$value'.trim(), isNotEmpty);
      }
    }
  });

  test('every type the server publishes is one this app draws', () {
    expect((components['sections'] as Map).keys.toSet(),
        everyElement(isIn(ThemeCapabilities.components)));
  });
}
