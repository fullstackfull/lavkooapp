import 'dart:ui' show Color, FontWeight, Brightness;

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';

/// The complete look a theme on the signature engine arrives with, already read and inside its
/// ranges: every value is one the contract allows, whatever the server sent.
///
/// The app has one theme, so there is always one: what the server does not say, says wrongly or, being
/// an old one, knows nothing of is as LAVKOO Signature Glass has it.
@immutable
class Experience {
  const Experience._(this._values);

  /// The contract's own defaults: LAVKOO Signature Glass.
  static final Experience signature = Experience.fromJson(null);

  factory Experience.fromJson(Object? json) => Experience._({
        for (final group in ExperienceContract.groups.entries)
          group.key: {
            for (final field in group.value.entries)
              field.key: field.value.accept(_at(json, group.key, field.key)) ??
                  field.value.fallback,
          },
      });

  static Object? _at(Object? json, String group, String key) {
    final values = json is Map ? json[group] : null;
    return values is Map ? values[key] : null;
  }

  final Map<String, Map<String, Object>> _values;

  ExperienceAppearance get appearance =>
      ExperienceAppearance._(_values['appearance']!);
  ExperiencePalette get light => ExperiencePalette._(_values['light']!);
  ExperiencePalette get dark => ExperiencePalette._(_values['dark']!);
  ExperienceTypography get typography =>
      ExperienceTypography._(_values['typography']!);
  ExperienceLayout get layout => ExperienceLayout._(_values['layout']!);
  ExperienceShape get shape => ExperienceShape._(_values['shape']!);
  ExperienceGlass get glass => ExperienceGlass._(_values['glass']!);
  ExperienceMotion get motion => ExperienceMotion._(_values['motion']!);
  ExperienceComponents get components =>
      ExperienceComponents._(_values['components']!);
  ExperienceSearch get search => ExperienceSearch._(_values['search']!);

  ExperiencePalette palette(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// This look moving as much as [level] allows, for a shopper who chose for themselves.
  Experience movingAs(String? level) => level == null || level == motion.level
      ? this
      : _having('motion', 'level', level);

  /// This look as one section of a page asks to be drawn in it. What it asks for that the contract
  /// does not know (`theme` among it) is not asked.
  Experience forSection({String? glass, String? imageRatio}) {
    final own = _choosing('glass', GlassPlace.hero.key, glass);
    return _sectionRatios.contains(imageRatio)
        ? own._having('layout', 'image_ratio', imageRatio!)
        : own;
  }

  /// A theme has no landscape photos, for its product cards are made for upright ones. A section
  /// may.
  static const Set<String> _sectionRatios = {
    'square',
    'portrait',
    'tall',
    'landscape',
  };

  /// This look standing on the brand's own colour: the light palette turned round, as the website
  /// turns it (`ExperienceStyles::brand`). Warnings and errors come from the palette that is read
  /// on such a ground.
  Experience get onBrand {
    final ground = light.primary;
    final ink = light.onPrimary;
    Color mixed(int share) => Color.lerp(ground, ink, share / 100)!;
    // Quiet words are the ink with a little of the ground in it, and no more of it than leaves
    // them readable.
    final quiet = [78, 86, 94]
        .map(mixed)
        .where((color) => contrastOf(color, mixed(15)) >= 4.5)
        .firstOrNull;
    final signs = isDarkColor(ground) ? dark : light;
    final colors = <String, Object>{
      ..._values['light']!,
      'primary': _written(ink),
      'on_primary': _written(ground),
      'background': _written(ground),
      'surface': _written(mixed(9)),
      'surface_alt': _written(mixed(15)),
      'text': _written(ink),
      'muted_text': _written(quiet ?? ink),
      'border': _written(mixed(26)),
      'glass_tint': _written(mixed(12)),
      'success': _written(signs.success),
      'warning': _written(signs.warning),
      'error': _written(signs.error),
    };

    return Experience._({..._values, 'light': colors, 'dark': colors});
  }

  static String _written(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// This look with what [said] has otherwise laid over it. What the contract does not allow stays as it is here.
  Experience wearing(Map<String, dynamic> said) => Experience._({
        for (final group in ExperienceContract.groups.entries)
          group.key: {
            for (final field in group.value.entries)
              field.key: field.value.accept(_at(said, group.key, field.key)) ??
                  _values[group.key]![field.key]!,
          },
      });

  Experience _choosing(String group, String key, String? option) {
    final field = ExperienceContract.groups[group]![key]! as ChoiceField;
    return option == null || !field.options.contains(option)
        ? this
        : _having(group, key, option);
  }

  Experience _having(String group, String key, Object value) => Experience._({
        ..._values,
        group: {..._values[group]!, key: value},
      });

  /// What [fromJson] reads back as this same look, for the copy kept on the phone.
  Map<String, dynamic> toJson() => {
        'schema_version': ExperienceContract.schemaVersion,
        'engine': ExperienceContract.engine,
        'preset': ExperienceContract.preset,
        ..._values,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Experience &&
          _values.keys.every(
              (group) => mapEquals(_values[group], other._values[group])));

  @override
  int get hashCode =>
      Object.hashAll([for (final group in _values.values) ...group.values]);
}

/// One group of a look: the values under it, each already of the type its name promises.
abstract class _Group {
  const _Group(this._values);

  final Map<String, Object> _values;

  String word(String key) => _values[key]! as String;
  double number(String key) => (_values[key]! as int).toDouble();

  /// A value measured in per cent, as the part of one it stands for.
  double part(String key) => number(key) / 100;
  bool flag(String key) => _values[key]! as bool;
}

/// How much two colours differ in light, as WCAG measures it.
double contrastOf(Color one, Color other) {
  final light = one.computeLuminance() + .05;
  final dark = other.computeLuminance() + .05;
  return light > dark ? light / dark : dark / light;
}

/// Whether pale words are the ones to be read on [ground].
bool isDarkColor(Color ground) =>
    contrastOf(ground, const Color(0xFFFFFFFF)) >
    contrastOf(ground, const Color(0xFF000000));

enum LookColorMode { light, dark, system }

class ExperienceAppearance extends _Group {
  const ExperienceAppearance._(super.values);

  LookColorMode get colorMode =>
      LookColorMode.values.byName(word('color_mode'));
  bool get allowToggle => flag('allow_toggle');
}

class ExperiencePalette extends _Group {
  const ExperiencePalette._(super.values);

  /// This palette with other colours under the names in [colours].
  ExperiencePalette replacing(Map<String, String> colours) =>
      colours.isEmpty ? this : ExperiencePalette._({..._values, ...colours});

  Color color(String role) =>
      Color(0xFF000000 | int.parse(word(role).substring(1), radix: 16));

  Color get primary => color('primary');
  Color get onPrimary => color('on_primary');
  Color get accent => color('accent');
  Color get onAccent => color('on_accent');
  Color get background => color('background');
  Color get surface => color('surface');
  Color get surfaceAlt => color('surface_alt');
  Color get text => color('text');
  Color get mutedText => color('muted_text');
  Color get border => color('border');
  Color get highlight => color('highlight');
  Color get success => color('success');
  Color get warning => color('warning');
  Color get error => color('error');
  Color get glassTint => color('glass_tint');
}

class ExperienceTypography extends _Group {
  const ExperienceTypography._(super.values);

  /// The family the words of a language are set in, or null for the phone's own.
  String? family(String languageCode) =>
      switch (word(languageCode == 'ar' ? 'family_ar' : 'family_en')) {
        'tajawal' => 'Tajawal',
        'montserrat' => 'Montserrat',
        _ => null,
      };

  double get scale => part('scale');
  FontWeight get headingWeight => _weight('heading_weight');
  FontWeight get bodyWeight => _weight('body_weight');
  double get lineHeight => part('line_height');

  FontWeight _weight(String key) =>
      FontWeight.values[int.parse(word(key)) ~/ 100 - 1];
}

class ExperienceLayout extends _Group {
  const ExperienceLayout._(super.values);

  double get sectionSpacing => number('section_spacing_mobile');

  /// The most of the screen's height that a hero may take.
  double get heroMost => part('hero_height_mobile');
  double get gridGap => number('grid_gap');
  int get columns => number('columns_mobile').round();

  /// How many products stand side by side on a page [width] wide.
  int columnsAt(double width) =>
      width < 600 ? columns : number('columns_tablet').round();

  /// Width over height of a product's photo.
  double get imageAspect => switch (word('image_ratio')) {
        'portrait' => 4 / 5,
        'tall' => 3 / 4,
        'landscape' => 4 / 3,
        _ => 1,
      };
}

class ExperienceShape extends _Group {
  const ExperienceShape._(super.values);

  double get radiusCard => number('radius_card');
  double get radiusButton => number('radius_button');
  double get radiusInput => number('radius_input');
  double get borderWidth => number('border_width');
  double get shadow => part('shadow');
  double get iconSize => number('icon_size');
  double get gradient => part('gradient');
}

/// The places that may be made of glass. The menu is not one of them: it stands beside the page and
/// not over it, so there is nothing for a glass to show.
enum GlassPlace {
  header('header'),
  mobileNav('mobile_nav'),
  hero('hero'),
  buyBar('buy_bar');

  const GlassPlace(this.key);

  final String key;
}

class ExperienceGlass extends _Group {
  const ExperienceGlass._(super.values);

  bool get enabled => flag('enabled');
  double get blur => number('blur');
  double get opacity => part('opacity');
  double get tintStrength => part('tint_strength');
  double get reflection => part('reflection');
  double get borderOpacity => part('border_opacity');
  double get radius => number('radius');
  double get shadow => part('shadow');
  bool get fallbackIsTranslucent => word('fallback') == 'translucent';
  int get maxLiveLayers => number('max_live_layers').round();

  /// Whether [place] is glass: `inherit` follows the switch for all of them.
  bool isGlass(GlassPlace place) => enabled && word(place.key) != 'solid';
}

/// The movements a theme can switch off one by one.
enum MotionFeature {
  header('header'),
  page('page'),
  productImage('product_image'),
  addToCart('add_to_cart'),
  wishlist('wishlist'),
  reveal('reveal'),
  gallery('gallery'),
  themeReveal('theme_reveal'),
  mobileNav('mobile_nav'),
  celebration('celebration'),
  pauseButton('pause_button');

  const MotionFeature(this.key);

  final String key;
}

class ExperienceMotion extends _Group {
  const ExperienceMotion._(super.values);

  String get level => word('level');
  double get speed => part('speed');
  double get duration => number('duration');
  double get delay => number('delay');
  double get stagger => number('stagger');
  double get distance => number('distance');
  String get easing => word('easing');
  bool get fadesWhenReduced => word('reduced_motion') == 'fade';
  bool allows(MotionFeature feature) => flag(feature.key);
}

enum LookHeader { capsule, bar, centered }

enum LookHero { stage, editorial, immersive }

enum LookProductCard { signature, minimal, framed }

enum LookCategory { tiles, circles, pills }

enum LookButton { solid, gradient, outline }

enum LookBadge { pill, soft, corner }

/// How a card tells the colours its product comes in.
enum LookCardPictures { single, swipe }

enum LookShades { count, dots, pick, none }

enum LookLoading { shimmer, pulse, none }

/// What the field to search in shows while it is empty.
class ExperienceSearch extends _Group {
  const ExperienceSearch._(super.values);

  List<String> examplesIn(String language) {
    final english = language == 'en' ? word('examples_en') : '';
    final lines = english.isEmpty ? word('examples') : english;
    return lines.isEmpty ? const [] : lines.split('\n');
  }
}

class ExperienceComponents extends _Group {
  const ExperienceComponents._(super.values);

  LookHeader get header => LookHeader.values.byName(word('header'));
  LookHero get hero => LookHero.values.byName(word('hero'));
  LookProductCard get productCard =>
      LookProductCard.values.byName(word('product_card'));
  LookCategory get category => LookCategory.values.byName(word('category'));
  bool get bannerIsSoft => word('banner') == 'soft';
  LookButton get button => LookButton.values.byName(word('button'));
  LookCardPictures get cardPictures =>
      LookCardPictures.values.byName(word('card_pictures'));

  /// Whether the card of a product that is gone can be asked to tell when it is back.
  bool get tellsWhenBack => word('sold_out') == 'tell_me';
  LookShades get shades => LookShades.values.byName(word('shades'));
  LookBadge get badge => LookBadge.values.byName(word('badge'));
  bool get navFloats => word('mobile_nav') == 'floating';
  bool get galleryHasThumbnails => word('gallery') == 'thumbnails';
  bool get listsShades => word('page_shades') == 'sheet';
  bool get pricesOptions => word('option_prices') == 'inside';
  LookLoading get loading => LookLoading.values.byName(word('loading'));
}
