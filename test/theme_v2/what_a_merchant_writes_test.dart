import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';

import '../the_apps_letters.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';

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
}
