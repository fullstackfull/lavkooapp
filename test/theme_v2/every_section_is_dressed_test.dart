import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';

import '../the_apps_letters.dart';
import 'a_film_that_plays.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

/// What the builder offers on every section is applied to every section the app draws, in one
/// place, and a section that asks for none of it is drawn as it was before there was any.
final Map<String, dynamic> _excused = json.decode(
        File('test/fixtures/website_only_settings.json').readAsStringSync())
    as Map<String, dynamic>;

/// One value of each setting that is not the one it starts with, and what it stands beside.
const Map<String, (Object, Map<String, dynamic>)> _moved = {
  'background': ('#D9C7A8', {}),
  'padding_top': (96, {}),
  'padding_bottom': (0, {}),
  'width': ('full', {}),
  'alignment': ('end', {}),
  'heading_style': ('editorial', {}),
  'section_scheme': ('brand', {}),
  'frame': ('box', {}),
  'frame_radius': (4, {'frame': 'box'}),
  'frame_border': ('accent', {'frame': 'box'}),
  'frame_shadow': ('deep', {'frame': 'box'}),
  'section_glass': ('glass', {'frame': 'box'}),
  'image_ratio': ('tall', {}),
  'section_motion': ('zoom', {}),
  'motion_direction': ('down', {'section_motion': 'rise'}),
  'motion_intensity': ('strong', {'section_motion': 'rise'}),
  'motion_duration': (2000, {'section_motion': 'rise'}),
  'motion_delay': (600, {'section_motion': 'rise'}),
  'motion_easing': ('linear', {'section_motion': 'rise'}),
  'motion_stagger': (false, {'section_motion': 'rise'}),
};

/// What only shows while the page is scrolled, which has a test of its own below.
const Set<String> _whileScrolling = {'motion_trigger', 'motion_repeat'};

const List<Duration> _asItComes = [
  Duration.zero,
  Duration(milliseconds: 100),
  Duration(milliseconds: 220),
  Duration(milliseconds: 420),
  Duration(milliseconds: 1500),
];

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AFilmThatPlays.install();
    PicturesOnTheirWay.install();
    await readTheAppsLetters();
  });

  // The row that stands for a screen of the app is no section: the screen is drawn in its place, and
  // the server gives it none of what every section carries. What is drawn on the cards of the
  // products has no place on the page to be dressed.
  final types = (components['sections'] as Map<String, dynamic>)
      .keys
      .where((type) => type != 'page_core' && type != 'product_signs');

  test('nothing that every section carries is left out of this file', () {
    expect({
      ..._moved.keys,
      ..._whileScrolling,
      ...(_excused['every_section'] as Map).keys,
    }, settingsOfEverySection.keys.toSet());
  });

  for (final MapEntry(key: setting, value: (value, beside)) in _moved.entries) {
    testWidgets('$setting changes how a section is drawn', (tester) async {
      Future<List<String>> show(Map<String, dynamic> settings) => draw(tester,
          aSection('product_slider', settings: {'style': 'grid', ...settings}),
          at: _asItComes);

      expect(await show({...beside, setting: value}),
          isNot(equals(await show(beside))));
      await leave(tester);
    });
  }

  /// The most telling of them, on each type: a type that drew its own frame would ignore them.
  const everywhere = <String, Map<String, dynamic>>{
    'background': {'background': '#D9C7A8'},
    'padding_top': {'padding_top': 96},
    'padding_bottom': {'padding_bottom': 0},
    'section_scheme': {'section_scheme': 'brand'},
    'frame': {'frame': 'box'},
    'width=full': {'width': 'full'},
    'width=narrow': {'width': 'narrow'},
    'section_motion': {'section_motion': 'zoom'},
  };
  const phone = Size(360, 800);
  const tablet = Size(1000, 800);
  for (final type in types) {
    testWidgets('$type is dressed like every other', (tester) async {
      final plain = {
        for (final screen in [phone, tablet])
          screen: await draw(tester, aSection(type),
              at: _asItComes, screen: screen),
      };
      final ignored = <String>[];
      for (final MapEntry(:key, value: settings) in everywhere.entries) {
        // A phone is narrower than a narrow section.
        final screen = key == 'width=narrow' ? tablet : phone;
        final dressed = await draw(tester, aSection(type, settings: settings),
            at: _asItComes, screen: screen);
        if (listEquals(plain[screen], dressed)) ignored.add(key);
        expect(tester.takeException(), isNull, reason: '$type, $key');
      }
      await leave(tester);

      expect(
          ignored,
          unorderedEquals((_excused[type] as Map? ?? {})
              .keys
              .expand((key) =>
                  key == 'width' ? const ['width=full', 'width=narrow'] : [key])
              .where(everywhere.containsKey)));
    });

    testWidgets('$type that asks for nothing is drawn as it always was',
        (tester) async {
      // A server of before, or a page published then, says nothing of what every section carries.
      late List<String> before, untouched;
      // Where a clock runs, a second may pass between the two.
      for (var time = 0; time < 3; time++) {
        before = await draw(tester, aSection(type), at: _asItComes);
        untouched = await draw(
            tester,
            aSection(type, settings: {
              for (final MapEntry(:key, value: field)
                  in settingsOfEverySection.entries)
                key: field['default'],
            }),
            at: _asItComes);
        if (listEquals(before, untouched)) break;
      }
      await leave(tester);

      expect(unlike(before, untouched), 'nothing');
    });
  }

  testWidgets(
      'a section below may come in as the page opens, or once it is seen',
      (tester) async {
    Future<double> opacityBelow(String trigger) async {
      await draw(
          tester,
          aSection('section_heading', settings: {
            'title': 'Far below',
            'section_motion': 'fade',
            'motion_trigger': trigger,
          }),
          above: 2000,
          at: const [Duration.zero, Duration(seconds: 3)]);
      return tester
          .widgetList<Opacity>(find.ancestor(
              of: find.text('Far below'), matching: find.byType(Opacity)))
          .fold<double>(1, (seen, box) => seen * box.opacity);
    }

    expect(await opacityBelow('page_opens'), 1);
    expect(await opacityBelow('seen'), 0);

    // Once it is scrolled to, it is there.
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -2000));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(
        tester
            .widget<Opacity>(find
                .ancestor(
                    of: find.text('Far below'), matching: find.byType(Opacity))
                .first)
            .opacity,
        1);
    await leave(tester);
  });

  testWidgets('a section comes in again each time where that was asked for',
      (tester) async {
    Future<double> afterComingBack(String repeat) async {
      await draw(
          tester,
          aSection('section_heading', settings: {
            'title': 'Seen twice',
            'section_motion': 'fade',
            'motion_duration': 1000,
            'motion_repeat': repeat,
          }),
          below: 3000,
          at: const [Duration.zero, Duration(seconds: 2)]);
      final page =
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      Future<void> to(double place) async {
        page.jumpTo(place);
        await tester.pump();
        await tester.pump();
      }

      await to(2000);
      await to(0);
      await tester.pump(const Duration(milliseconds: 100));
      return tester
          .widget<Opacity>(find
              .ancestor(
                  of: find.text('Seen twice'), matching: find.byType(Opacity))
              .first)
          .opacity;
    }

    expect(await afterComingBack('once'), 1);
    expect(await afterComingBack('every_time'), lessThan(1));
    await leave(tester);
  });

  testWidgets('nothing is hidden or moved for who asked for less movement',
      (tester) async {
    for (final motion in ['rise', 'zoom', 'blur', 'wipe', 'fade']) {
      await draw(
          tester,
          aSection('section_heading', settings: {
            'title': 'Always here',
            'section_motion': motion,
            'motion_delay': 2000,
          }),
          isReduced: true,
          at: const [Duration.zero, Duration(milliseconds: 400)]);
      expect(
          tester
              .widgetList<Opacity>(find.ancestor(
                  of: find.text('Always here'), matching: find.byType(Opacity)))
              .every((box) => box.opacity == 1),
          isTrue,
          reason: motion);
    }
    await leave(tester);
  });

  testWidgets('the banners of a look go from edge to edge where it says so',
      (tester) async {
    final edge = lookOf(const {
      'components': {'banner': 'edge'},
    });
    for (final type in [
      'split_banner', 'banner_strip', 'promotional_banner', 'store_banner', //
      'banner_mosaic', 'interest_tiles', 'category_showcase',
    ]) {
      final soft = await draw(tester, aSection(type));
      expect(listEquals(soft, await draw(tester, aSection(type), look: edge)),
          isFalse,
          reason: type);
      expect(tester.takeException(), isNull);
    }
    await leave(tester);
  });

  test('its words can be read in every set of colours, by day and by night',
      () {
    for (final brightness in Brightness.values) {
      for (final scheme in ['light', 'dark', 'brand']) {
        final palette =
            lookOf(const {}, brightness).forSection(scheme: scheme).palette;
        for (final (ink, ground) in [
          (palette.text, palette.background),
          (palette.text, palette.surface),
          (palette.mutedText, palette.background),
          (palette.mutedText, palette.surface),
          (palette.onPrimary, palette.primary),
          (palette.primary, palette.surface),
        ]) {
          expect(contrastOf(ink, ground), greaterThanOrEqualTo(4.5),
              reason: '$scheme on a page by $brightness: $ink on $ground');
        }
      }
    }
  });
}
