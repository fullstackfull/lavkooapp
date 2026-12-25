import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import 'worn.dart';

/// What the server's presets change of the light palette (`ExperiencePresets`); the dark one is the
/// contract's in all of them.
const Map<String, Map<String, dynamic>> presetPalettes = {
  'signature_glass': {},
  'forest': {},
  'pure_ivory': {
    'background': '#FBF9F2',
    'surface': '#FFFFFF',
    'surface_alt': '#F7F4EA',
    'border': '#E6E1D2',
  },
  'soft_beauty': {
    'primary': '#1E5B4C',
    'on_primary': '#FFFDF7',
    'accent': '#D9A3AD',
    'on_accent': '#0B2E22',
    'background': '#FAF5F1',
    'surface': '#FFFDFB',
    'surface_alt': '#F1E4E2',
    'border': '#E8D9D6',
    'glass_tint': '#FBEFF0',
  },
  'celebration': {
    'background': '#FBF5EA',
    'surface_alt': '#F1E3CD',
    'border': '#E4D2B6',
    'glass_tint': '#FFF6E6',
  },
};

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  test('every preset of the contract is measured here', () {
    expect(presetPalettes.keys.toSet(), ExperienceContract.presets.toSet());
  });

  for (final preset in presetPalettes.entries) {
    for (final brightness in Brightness.values) {
      test('${preset.key} ${brightness.name}: words can be read', () {
        final look = LavkooLook(
            experienceOf({'preset': preset.key, 'light': preset.value}),
            brightness);
        final colors = look.palette;
        final button = look.glow(colors.primary).colors;

        for (final (name, ink, ground) in [
          ('text on page', colors.text, colors.background),
          ('text on card', colors.text, colors.surface),
          ('text on tile', colors.text, colors.surfaceAlt),
          ('quiet text on page', colors.mutedText, colors.background),
          ('quiet text on card', colors.mutedText, colors.surface),
          ('quiet text on tile', colors.mutedText, colors.surfaceAlt),
          ('button', colors.onPrimary, colors.primary),
          ('lit end of a button', colors.onPrimary, button.last),
          ('badge', colors.onAccent, colors.accent),
          ('error', colors.error, colors.surface),
          ('success', colors.success, colors.surface),
          ('warning', colors.warning, colors.surface),
        ]) {
          expect(contrast(ink, ground), greaterThanOrEqualTo(4.5),
              reason: name);
        }
      });
    }
  }

  test('the theme takes its colours, corners and letters from the look', () {
    final look = lookOf({
      'shape': {'radius_button': 9}
    });
    final english = signatureTheme(look, languageCode: 'en');
    final arabic = signatureTheme(look, languageCode: 'ar');

    expect(english.colorScheme.primary, look.palette.primary);
    expect(english.scaffoldBackgroundColor, look.palette.background);
    expect(english.textTheme.bodyMedium!.fontFamily, 'Montserrat');
    expect(arabic.textTheme.bodyMedium!.fontFamily, 'Tajawal');
    expect(
        english.elevatedButtonTheme.style!.shape!.resolve({}),
        isA<RoundedRectangleBorder>().having((shape) => shape.borderRadius,
            'corners', BorderRadius.circular(9)));
  });
}
