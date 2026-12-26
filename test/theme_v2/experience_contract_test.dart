import 'dart:convert';
import 'dart:io';

import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The document the server publishes of what a look may hold, copied beside this test. When the
/// server's contract moves, the copy is renewed and this file says what the app does not know yet.
final Map<String, dynamic> document = json.decode(
        File('test/fixtures/experience_contract.json').readAsStringSync())
    as Map<String, dynamic>;

Map<String, dynamic> look(
        [Map<String, dynamic> groups = const <String, dynamic>{}]) =>
    <String, dynamic>{'engine': 'signature', ...groups};

void main() {
  group('the app and the server read a look through the same table', () {
    test('the same version, engine, preset and web-only values', () {
      expect(ExperienceContract.schemaVersion, document['schema_version']);
      expect(document['engine'], ExperienceContract.engine);
      expect(document['preset'], ExperienceContract.preset);
      expect(ExperienceContract.webOnly, document['web_only']);
    });

    test('the same groups and fields, with the same defaults and ranges', () {
      final Map<String, dynamic> known = <String, dynamic>{
        for (final group in ExperienceContract.groups.entries)
          group.key: <String, dynamic>{
            for (final field in group.value.entries)
              field.key: switch (field.value) {
                final ColorField field => {
                    'type': 'color',
                    'default': field.fallback,
                  },
                final ChoiceField field => {
                    'type': 'select',
                    'default': field.fallback,
                    'options': field.options,
                  },
                final LinesField field => {
                    'type': 'lines',
                    'default': field.fallback,
                    'most': field.most,
                    'longest': field.longest,
                  },
                final FlagField field => {
                    'type': 'boolean',
                    'default': field.fallback,
                  },
                final NumberField field => {
                    'type': 'number',
                    'default': field.fallback,
                    'min': field.min,
                    'max': field.max,
                  },
              },
          },
      };
      final Map<String, dynamic> published =
          (document['groups'] as Map<String, dynamic>).map(
        (group, fields) => MapEntry(
          group,
          (fields as Map<String, dynamic>).map((key, field) => MapEntry(
              key,
              Map<String, dynamic>.of(field as Map<String, dynamic>)
                ..remove('unit'))),
        ),
      );

      expect(known, published);
    });

    test('the same easings', () {
      expect(
        ExperienceContract.easings
            .map((name, Cubic c) => MapEntry(name, [c.a, c.b, c.c, c.d])),
        document['easings'],
      );
    });

    test('the same levels of movement', () {
      expect(
        ExperienceContract.motionLevels.map((name, rule) => MapEntry(name, {
              'time': rule.time,
              'distance': rule.distance,
              'stagger': rule.stagger,
              'shared_images': rule.sharedImages,
              'continuous': rule.continuous,
            })),
        document['motion_levels'],
      );
    });

    test('the example the server publishes is read value for value', () {
      final example = document['example'] as Map<String, dynamic>;
      final written = Experience.fromJson(example).toJson();

      for (final entry in example.entries) {
        entry.value is Map
            ? expect(written[entry.key],
                containsPairsOf(entry.value as Map<String, dynamic>))
            : expect(written[entry.key], entry.value);
      }
    });
  });

  group('what cannot be read falls back, value by value', () {
    test('there is one theme, whatever the server says or does not say', () {
      for (final Object? sent in <Object?>[
        null,
        'signature',
        <dynamic>[],
        <String, dynamic>{},
        <String, dynamic>{'engine': 'classic'},
        <String, dynamic>{'engine': 'from_the_future'},
        look(),
        look({'preset': 'neon'}),
      ]) {
        expect(Experience.fromJson(sent), Experience.signature,
            reason: '$sent');
      }
      expect(Experience.signature.toJson()['preset'], 'signature_glass');
    });

    test('and its own values stand under a name the app does not know', () {
      final read = Experience.fromJson(look({
        'preset': 'forest',
        'shape': {'radius_card': 6},
      }));
      expect(read.shape.radiusCard, 6);
      expect(read.toJson()['light'], Experience.signature.toJson()['light']);
    });

    test('a number outside its range is brought to the edge of it', () {
      final read = Experience.fromJson(look({
        'glass': {'blur': 400, 'opacity': 0, 'max_live_layers': 99},
        'shape': {'radius_card': '-3', 'border_width': 1.6},
      }));

      expect(read.glass.blur, 30);
      expect(read.glass.opacity, .20);
      expect(read.glass.maxLiveLayers, 4);
      expect(read.shape.radiusCard, 0);
      expect(read.shape.borderWidth, 2);
    });

    test('a value of the wrong kind gives way to the default', () {
      final read = Experience.fromJson(look({
        'light': {'primary': 'red', 'accent': '#abcdef', 'text': 7},
        'glass': {'blur': true, 'enabled': 'maybe', 'header': 'crystal'},
        'motion': 'fast',
        'typography': {'scale': double.nan},
        'something_new': {'field': 1},
      }));

      expect(read.light.word('primary'), '#053522');
      expect(read.light.word('accent'), '#ABCDEF');
      expect(read.light.word('text'), '#0B2E22');
      expect(read.glass.blur, 14);
      expect(read.glass.enabled, isTrue);
      expect(read.glass.isGlass(GlassPlace.header), isTrue);
      expect(read.motion.level, 'elegant');
      expect(read.typography.scale, 1);
    });

    test('a place made of glass follows the switch for all of them', () {
      final off = Experience.fromJson(look({
        'glass': {'enabled': false, 'header': 'glass', 'hero': 'inherit'},
      }));
      final on = Experience.fromJson(look({
        'glass': {'hero': 'inherit', 'buy_bar': 'solid'},
      }));

      expect(off.glass.isGlass(GlassPlace.header), isFalse);
      expect(off.glass.isGlass(GlassPlace.hero), isFalse);
      expect(on.glass.isGlass(GlassPlace.hero), isTrue);
      expect(on.glass.isGlass(GlassPlace.buyBar), isFalse);
    });
  });

  test('what is kept for the website is not missed, and does no harm if sent',
      () {
    final sent = document['example'] as Map<String, dynamic>;
    for (final MapEntry(key: group, value: names)
        in ExperienceContract.webOnly.entries) {
      for (final name in names) {
        expect((sent[group] as Map).containsKey(name), isFalse,
            reason: '$group.$name');
      }
    }
    final older = Experience.fromJson({
      ...sent,
      'glass': {...sent['glass'] as Map<String, dynamic>, 'drawer': 'glass'},
    });
    final now = Experience.fromJson(sent);

    expect(now.glass.enabled, isTrue);
    for (final place in GlassPlace.values) {
      expect(older.glass.isGlass(place), now.glass.isGlass(place),
          reason: place.key);
    }
  });

  group('the tokens of a page carry the look', () {
    test('through the copy kept on the phone', () {
      final tokens = ThemeTokens.fromJson(<String, dynamic>{
        'colors': {'primary': '#053522'},
        'experience': document['example'],
      });
      final kept = ThemeTokens.fromJson(
          json.decode(json.encode(tokens.toJson())) as Map<String, dynamic>);

      expect(kept.experience, tokens.experience);
    });

    test('and a page of an older server is drawn in the look the app holds',
        () {
      expect(
          ThemeTokens.fromJson(<String, dynamic>{
            'colors': {'primary': '#053522'},
          }).experience,
          Experience.signature);
      expect(ThemePayload.none.tokens.experience, Experience.signature);
    });
  });

  group('the time and the way of a movement', () {
    LavkooMotion measured(Map<String, dynamic> motion,
            {bool reduced = false}) =>
        LavkooMotion.measured(
            Experience.fromJson(look({'motion': motion})).motion,
            reduced: reduced);

    test('are the server\'s for every level', () {
      // ExperienceMotion::measured of the same values.
      final expected = <String, List<int>>{
        'off': [0, 0, 0],
        'subtle': [252, 8, 0],
        'elegant': [420, 24, 60],
        'enhanced': [504, 36, 60],
      };

      expected.forEach((level, values) {
        final motion = measured({'level': level});
        expect(
          [
            motion.duration.inMilliseconds,
            motion.distance.round(),
            motion.stagger.inMilliseconds,
          ],
          values,
          reason: level,
        );
      });
    });

    test('are shorter at a higher speed and longer at a lower one', () {
      expect(measured({'speed': 150}).duration.inMilliseconds, 280);
      expect(measured({'speed': 50}).duration.inMilliseconds, 840);
    });

    test('the wait before a long list stops growing', () {
      final motion = measured({'delay': 100});
      expect(motion.startOf(2).inMilliseconds, 220);
      expect(motion.startOf(40), motion.startOf(6));
    });

    test('one movement can be switched off and the others stay', () {
      final motion = measured({'wishlist': false});
      expect(motion.moves(MotionFeature.wishlist), isFalse);
      expect(motion.moves(MotionFeature.addToCart), isTrue);
      expect(motion.allows(MotionFeature.celebration), isFalse);
    });

    test(
        'reduced motion leaves a short fade, or nothing where the theme says so',
        () {
      final fade = measured({'level': 'enhanced'}, reduced: true);
      expect(fade.duration, const Duration(milliseconds: 120));
      expect(fade.distance, 0);
      expect(fade.sharedImages, isFalse);
      expect(fade.continuous, isFalse);
      expect(fade.moves(MotionFeature.page), isFalse);

      expect(measured({'reduced_motion': 'none'}, reduced: true).duration,
          Duration.zero);
      expect(measured({'level': 'off'}, reduced: true).duration, Duration.zero);
    });
  });
}

Matcher containsPairsOf(Map<String, dynamic> pairs) => allOf(
    pairs.entries.map((pair) => containsPair(pair.key, pair.value)).toList());
