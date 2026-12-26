import 'package:flutter/animation.dart';

/// What one value of a look may be.
///
/// The website, the server and this app read a look through the same table; the server's own is
/// `ExperienceContract`, and `test/theme_v2/experience_contract_test.dart` holds this one to the
/// document it publishes. A name is never reused for another meaning.
sealed class LookField {
  const LookField();

  Object get fallback;

  /// The value as this field takes it, or null when it cannot be read as one.
  Object? accept(Object? value);
}

class ColorField extends LookField {
  const ColorField(this.fallback);

  @override
  final String fallback;

  static final RegExp _hex = RegExp(r'^#[0-9A-Fa-f]{6}$');

  @override
  String? accept(Object? value) =>
      value is String && _hex.hasMatch(value) ? value.toUpperCase() : null;
}

class ChoiceField extends LookField {
  const ChoiceField(this.fallback, this.options);

  @override
  final String fallback;
  final List<String> options;

  @override
  String? accept(Object? value) => options.contains('$value') ? '$value' : null;
}

class FlagField extends LookField {
  const FlagField(this.fallback);

  @override
  final bool fallback;

  @override
  bool? accept(Object? value) => switch ('$value'.trim().toLowerCase()) {
        'true' || '1' || 'on' || 'yes' => true,
        'false' || '0' || 'off' || 'no' => false,
        _ => null,
      };
}

class NumberField extends LookField {
  const NumberField(this.fallback, this.min, this.max);

  @override
  final int fallback;
  final int min;
  final int max;

  @override
  int? accept(Object? value) {
    final num? number = switch (value) {
      final num given => given,
      final String given => num.tryParse(given.trim()),
      _ => null,
    };
    return number == null || !number.isFinite
        ? null
        : number.round().clamp(min, max);
  }
}

/// Short lines of plain text, [most] of them and none longer than [longest].
class LinesField extends LookField {
  const LinesField({required this.most, required this.longest});

  @override
  final String fallback = '';
  final int most;
  final int longest;

  @override
  String? accept(Object? value) => value is! String
      ? null
      : value
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .take(most)
          .map((line) => String.fromCharCodes(line.runes.take(longest)))
          .join('\n');
}

/// What each level of movement allows. [time] and [distance] are per cent of what the theme chose.
class MotionLevelRule {
  const MotionLevelRule({
    required this.time,
    required this.distance,
    required this.stagger,
    required this.sharedImages,
    required this.continuous,
  });

  final int time;
  final int distance;
  final bool stagger;
  final bool sharedImages;
  final bool continuous;
}

abstract final class ExperienceContract {
  static const int schemaVersion = 2;

  /// The one engine and the one preset there are, LAVKOO Signature Glass.
  static const String engine = 'signature';
  static const String preset = 'signature_glass';

  /// What only the website draws. The server leaves these out of the app's payload.
  static const Map<String, List<String>> webOnly = {
    'layout': [
      'container_width',
      'columns_desktop',
      'columns_tablet',
      'section_spacing',
    ],
    'components': ['footer', 'search', 'departments'],
    'glass': ['chips', 'drawer'],
  };

  static const Map<String, Cubic> easings = {
    'standard': Cubic(0.2, 0, 0, 1),
    'gentle': Cubic(0.22, 1, 0.36, 1),
    'emphasized': Cubic(0.32, 0.72, 0, 1),
    'crisp': Cubic(0.2, 0.8, 0.2, 1),
    'linear': Cubic(0, 0, 1, 1),
  };

  static const Map<String, MotionLevelRule> motionLevels = {
    'off': MotionLevelRule(
        time: 0,
        distance: 0,
        stagger: false,
        sharedImages: false,
        continuous: false),
    'subtle': MotionLevelRule(
        time: 60,
        distance: 35,
        stagger: false,
        sharedImages: false,
        continuous: false),
    'elegant': MotionLevelRule(
        time: 100,
        distance: 100,
        stagger: true,
        sharedImages: true,
        continuous: false),
    'enhanced': MotionLevelRule(
        time: 120,
        distance: 150,
        stagger: true,
        sharedImages: true,
        continuous: true),
  };

  static const List<String> _glass = ['inherit', 'glass', 'solid'];

  static const Map<String, Map<String, LookField>> groups = {
    'appearance': {
      'color_mode': ChoiceField('light', ['light', 'dark', 'system']),
      'allow_toggle': FlagField(true),
    },
    'light': {
      'primary': ColorField('#053522'),
      'on_primary': ColorField('#F7F4EA'),
      'accent': ColorField('#C9A77E'),
      'on_accent': ColorField('#0B2E22'),
      'background': ColorField('#F7F4EA'),
      'surface': ColorField('#FFFDF7'),
      'surface_alt': ColorField('#ECE8DA'),
      'text': ColorField('#0B2E22'),
      'muted_text': ColorField('#4D6358'),
      'border': ColorField('#DDD7C5'),
      'highlight': ColorField('#D9A3AD'),
      'success': ColorField('#1E5B4C'),
      'warning': ColorField('#8A5200'),
      'error': ColorField('#A8283A'),
      'glass_tint': ColorField('#FFFDF7'),
    },
    'dark': {
      'primary': ColorField('#F7F4EA'),
      'on_primary': ColorField('#053522'),
      'accent': ColorField('#C9A77E'),
      'on_accent': ColorField('#0B2E22'),
      'background': ColorField('#04231A'),
      'surface': ColorField('#0A3325'),
      'surface_alt': ColorField('#114032'),
      'text': ColorField('#F7F4EA'),
      'muted_text': ColorField('#B9C7BC'),
      'border': ColorField('#235141'),
      'highlight': ColorField('#D9A3AD'),
      'success': ColorField('#8FD0B4'),
      'warning': ColorField('#F0C070'),
      'error': ColorField('#FFB3BC'),
      'glass_tint': ColorField('#0B2E22'),
    },
    'typography': {
      'family_ar': ChoiceField('tajawal', ['tajawal', 'system']),
      'family_en': ChoiceField('montserrat', ['montserrat', 'system']),
      'scale': NumberField(100, 90, 120),
      'heading_weight': ChoiceField('700', ['500', '700', '800']),
      'body_weight': ChoiceField('400', ['400', '500']),
      'line_height': NumberField(165, 140, 200),
    },
    'layout': {
      'container_width': NumberField(1280, 960, 1600),
      'section_spacing': NumberField(72, 16, 160),
      'section_spacing_mobile': NumberField(40, 8, 96),
      'hero_height_mobile': NumberField(52, 30, 80),
      'grid_gap': NumberField(20, 4, 48),
      'columns_desktop': NumberField(4, 2, 6),
      'columns_tablet': NumberField(3, 2, 4),
      'columns_mobile': NumberField(2, 1, 3),
      'image_ratio': ChoiceField('square', ['square', 'portrait', 'tall']),
    },
    'shape': {
      'radius_card': NumberField(24, 0, 40),
      'radius_button': NumberField(999, 0, 999),
      'radius_input': NumberField(16, 0, 32),
      'border_width': NumberField(1, 0, 3),
      'shadow': NumberField(40, 0, 100),
      'icon_size': NumberField(20, 16, 28),
      'gradient': NumberField(50, 0, 100),
    },
    'glass': {
      'enabled': FlagField(true),
      'blur': NumberField(14, 0, 30),
      'opacity': NumberField(64, 20, 100),
      'tint_strength': NumberField(60, 0, 100),
      'reflection': NumberField(70, 0, 100),
      'border_opacity': NumberField(65, 0, 100),
      'radius': NumberField(28, 0, 48),
      'shadow': NumberField(45, 0, 100),
      'header': ChoiceField('glass', _glass),
      'mobile_nav': ChoiceField('glass', _glass),
      'hero': ChoiceField('glass', _glass),
      'drawer': ChoiceField('solid', _glass),
      'buy_bar': ChoiceField('glass', _glass),
      'chips': ChoiceField('solid', _glass),
      'fallback': ChoiceField('solid', ['solid', 'translucent']),
      'max_live_layers': NumberField(3, 1, 4),
    },
    'motion': {
      'level': ChoiceField('elegant', ['off', 'subtle', 'elegant', 'enhanced']),
      'speed': NumberField(100, 50, 150),
      'duration': NumberField(420, 120, 900),
      'delay': NumberField(0, 0, 600),
      'stagger': NumberField(60, 0, 160),
      'distance': NumberField(24, 0, 64),
      'easing': ChoiceField(
          'gentle', ['standard', 'gentle', 'emphasized', 'crisp', 'linear']),
      'reduced_motion': ChoiceField('fade', ['none', 'fade']),
      'header': FlagField(true),
      'page': FlagField(true),
      'product_image': FlagField(true),
      'add_to_cart': FlagField(true),
      'wishlist': FlagField(true),
      'reveal': FlagField(true),
      'gallery': FlagField(true),
      'theme_reveal': FlagField(true),
      'mobile_nav': FlagField(true),
      'celebration': FlagField(false),
      'pause_button': FlagField(false),
    },
    'components': {
      'header': ChoiceField('capsule', ['capsule', 'bar', 'centered']),
      'search': ChoiceField('field', ['field', 'own_line', 'round']),
      'departments': ChoiceField('shelf', ['shelf', 'pictures', 'columns']),
      'hero': ChoiceField('stage', ['stage', 'editorial', 'immersive']),
      'product_card':
          ChoiceField('signature', ['signature', 'minimal', 'framed']),
      'card_pictures': ChoiceField('single', ['single', 'swipe']),
      'sold_out': ChoiceField('sign', ['sign', 'tell_me']),
      'shades': ChoiceField('count', ['count', 'dots', 'pick', 'none']),
      'category': ChoiceField('tiles', ['tiles', 'circles', 'pills']),
      'banner': ChoiceField('soft', ['soft', 'edge']),
      'footer': ChoiceField('brand', ['brand', 'light', 'compact']),
      'button': ChoiceField('solid', ['solid', 'gradient', 'outline']),
      'badge': ChoiceField('pill', ['pill', 'soft', 'corner']),
      'mobile_nav': ChoiceField('floating', ['floating', 'docked']),
      'gallery': ChoiceField('thumbnails', ['thumbnails', 'dots']),
      'page_shades': ChoiceField('all', ['all', 'sheet']),
      'option_prices': ChoiceField('none', ['none', 'inside']),
      'loading': ChoiceField('shimmer', ['shimmer', 'pulse', 'none']),
    },
    'search': {
      'examples': LinesField(most: 8, longest: 60),
      'examples_en': LinesField(most: 8, longest: 60),
    },
  };
}
