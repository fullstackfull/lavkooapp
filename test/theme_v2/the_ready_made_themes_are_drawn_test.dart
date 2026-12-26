import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

import '../a_shop_of_fakes.dart';
import '../the_apps_letters.dart';
import 'worn.dart';

/// Every page of the six ready-made themes, as the server of the shop answered this app for them, is drawn in both languages' reading
/// directions, light and dark, on a small phone, with letters of their own size and twice that.
///
/// `test/fixtures/the_ready_made_themes.json` holds the answers of `/api/v1/theme/home`, recorded with the headers of this build from a
/// throwaway shop the themes were installed and published in.
void main() {
  final themes = json.decode(
          File('test/fixtures/the_ready_made_themes.json').readAsStringSync())
      as Map<String, dynamic>;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await readTheAppsLetters();
  });

  Experience wornBy(String theme) => Experience.fromJson(
      Map<String, dynamic>.from(themes[theme]['tokens']['experience'] as Map));

  Future<void> draw(WidgetTester tester, String theme, List<dynamic> sections,
      {required String language,
      required Brightness brightness,
      required double text}) async {
    final registry = ThemeEngine.buildRegistry();
    final controller = DynamicThemeController(
        dynamicThemeServiceInterface: FakeThemeService());
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (at, given) in sections.indexed) {
      final section =
          ThemeSectionSchema.fromJson(Map<String, dynamic>.from(given as Map));
      expect(registry.supports(section.type), isTrue,
          reason: 'the server only sends what this build says it draws');

      await tester.pumpWidget(MultiProvider(
        key: ValueKey('$theme$at'),
        providers: aShopOfFakes(controller, registry, prefs),
        child: wearing(
          LavkooLook(wornBy(theme), brightness),
          SingleChildScrollView(
            child: Builder(
                builder: (context) =>
                    registry.render(context, section) ??
                    const SizedBox.shrink()),
          ),
          language: language,
          textScale: text,
          isReduced: true,
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull,
          reason: '$theme, section $at: ${section.type}');
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  }

  test('there are six, and no two of them wear the same look', () {
    expect(themes.keys, <String>[
      'signature_glass',
      'pure_ivory',
      'forest',
      'soft_beauty',
      'celebration',
      'classic'
    ]);
    expect(<String>{
      for (final theme in themes.values)
        json.encode(theme['tokens']['experience'])
    }, hasLength(6));
    expect(<String>{
      for (final theme in themes.values)
        [
          for (final section in theme['pages']['home']['ar'] as List)
            section['type']
        ].join()
    }, hasLength(6), reason: 'their home pages are put together differently');
  });

  for (final theme in themes.keys) {
    final pages = themes[theme]['pages'] as Map<String, dynamic>;
    for (final page in pages.keys) {
      for (final (language, brightness, text) in <(String, Brightness, double)>[
        ('ar', Brightness.light, 1),
        ('ar', Brightness.dark, 2),
        if (page == 'home') ('en', Brightness.dark, 1),
        if (page == 'home') ('en', Brightness.light, 2),
      ]) {
        testWidgets(
            '$theme, $page: $language, ${brightness.name}, letters times $text',
            (tester) => draw(
                tester, theme, pages[page][language] as List<dynamic>,
                language: language, brightness: brightness, text: text));
      }
    }
  }
}
