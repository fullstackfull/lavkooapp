import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/lavkoo_hero.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

import 'worn.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  for (final brightness in Brightness.values) {
    test('${brightness.name}: words can be read', () {
      final look = lookOf(const {}, brightness);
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
        expect(contrast(ink, ground), greaterThanOrEqualTo(4.5), reason: name);
      }
    });
  }

  test('the header of a page can be read on the palest photograph', () {
    final night = lookOf().night;
    final ground = Color.alphaBlend(
        LavkooEmergingPicture.night.withValues(alpha: EveningAbove.atItsFoot),
        Colors.white);
    final field = Color.alphaBlend(night.garden.fill, ground);

    for (final (name, ink, under) in [
      ('where to deliver', night.palette.text, ground),
      ('the words above it', night.garden.secondInk, ground),
      ('the arrow beside it', night.garden.sandText, ground),
      ('what the field says', night.garden.secondInk, field),
    ]) {
      expect(contrast(ink, under), greaterThanOrEqualTo(4.5), reason: name);
    }
  });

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
