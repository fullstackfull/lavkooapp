import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';

/// What the fifteen colours of a theme look like in the garden at night.
///
/// The server writes the contract's own colour wherever a merchant chose none, so a colour that is
/// still the contract's is drawn as the garden has it, and a colour a merchant chose is drawn as
/// they chose it.
abstract final class GardenPalette {
  static const Map<String, String> _day = {
    'on_accent': '#0A2A1E',
    'background': '#E5EDE3',
    'surface': '#FBFDF9',
    'surface_alt': '#DCE6DA',
    'text': '#06291B',
    'muted_text': '#415C50',
    'border': '#D0DCD0',
    'highlight': '#E3C294',
    'success': '#0B6348',
    'warning': '#764506',
    'error': '#8B2844',
    'glass_tint': '#FDFEFC',
  };

  static const Map<String, String> _night = {
    'primary': '#ECD0A6',
    'on_primary': '#0A2A1E',
    'on_accent': '#0A2A1E',
    'background': '#04140E',
    'surface': '#0B271C',
    'surface_alt': '#183F2F',
    'muted_text': '#9DB4A5',
    'border': '#213D31',
    'highlight': '#E3C294',
    'success': '#63DCAF',
    'warning': '#ECD0A6',
    'error': '#F4AEBB',
    'glass_tint': '#103426',
  };

  /// Whether the merchant left [role] as the contract has it.
  static bool isUsual(
      ExperiencePalette asked, Brightness brightness, String role) {
    final usual = ExperienceContract.groups[brightness.name]![role]!;
    return asked.word(role) == usual.fallback;
  }

  static ExperiencePalette of(Experience experience, Brightness brightness) {
    final asked = experience.palette(brightness);
    final garden = brightness == Brightness.dark ? _night : _day;
    return asked.replacing({
      for (final MapEntry(key: role, value: colour) in garden.entries)
        if (isUsual(asked, brightness, role)) role: colour,
    });
  }
}

/// The light of the garden at night: everything a surface, a lamp or a figure is painted with that
/// a theme has no name for. What a merchant chose of the theme's own colours is carried into it.
@immutable
class GardenColors {
  const GardenColors._({
    required this.ground,
    required this.lightAbove,
    required this.lightBelow,
    required this.pane,
    required this.paneOver,
    required this.edgeLit,
    required this.edge,
    required this.line,
    required this.strongLine,
    required this.fill,
    required this.strongFill,
    required this.shade,
    required this.secondInk,
    required this.sand,
    required this.sandBright,
    required this.sandText,
    required this.before,
    required this.rest,
    required this.good,
    required this.goodBright,
    required this.goodFill,
    required this.back,
    required this.backFill,
    required this.warningFill,
    required this.lamp,
    required this.lampInk,
    required this.lampGlow,
    required this.lampCard,
    required this.lampCardInk,
    required this.heat,
    required this.chart,
  });

  factory GardenColors.of(Experience experience, Brightness brightness) {
    final asked = experience.palette(brightness);
    final palette = GardenPalette.of(experience, brightness);
    bool isUsual(String role) => GardenPalette.isUsual(asked, brightness, role);
    final garden = brightness == Brightness.dark ? _night : _day;
    final isDark = brightness == Brightness.dark;

    final sand = isUsual('accent')
        ? null
        : _Readable(palette.accent, on: palette.surface, ink: palette.text);
    final lampCard = isUsual('accent')
        ? garden.lampCard
        : _lampOf(palette.accent, share: .5);

    return garden._with(
      ground: isUsual('background') ? null : _groundOf(palette.background),
      lightAbove: isUsual('accent')
          ? null
          : isDark
              ? palette.accent.withValues(alpha: .14)
              : Color.lerp(palette.accent, Colors.white, .55)!
                  .withValues(alpha: .7),
      lightBelow: isUsual('primary')
          ? null
          : isDark
              ? Color.lerp(palette.primary, Colors.black, .45)!
                  .withValues(alpha: .24)
              : Color.lerp(palette.primary, Colors.white, .65)!
                  .withValues(alpha: .6),
      pane: isUsual('surface')
          ? null
          : [
              for (final share in isDark ? [.62, .72, .8] : [.96, .88, .84])
                palette.surface.withValues(alpha: share),
            ],
      paneOver: isUsual('surface') ? null : palette.surface,
      sand: sand?.asMark,
      sandText: sand?.asText,
      sandBright: sand?.asText,
      lamp: isUsual('primary')
          ? isDark
              ? lampCard
              : null
          : _lampOf(palette.primary, share: .18),
      lampInk: palette.onPrimary,
      lampGlow: isUsual('primary') && isUsual('accent')
          ? null
          : (isDark ? palette.accent : palette.primary).withValues(alpha: .34),
      lampCard: lampCard,
      lampCardInk: palette.onAccent,
    );
  }

  /// The gradient a page stands on, from its top to its foot.
  final List<Color> ground;

  /// The two fields of light on it: the lamp above, the leaves below.
  final Color lightAbove;
  final Color lightBelow;

  /// A pane of the garden, from its top to its foot; and one that lies over others.
  final List<Color> pane;
  final Color paneOver;

  /// The upper edge of a pane under the ceiling's lamp, and of one further down.
  final Color edgeLit;
  final Color edge;
  final Color line;
  final Color strongLine;
  final Color fill;
  final Color strongFill;

  /// The shade a pane throws.
  final Color shade;

  /// Words between the ink and the quiet ones.
  final Color secondInk;

  final Color sand;
  final Color sandBright;
  final Color sandText;

  /// The period before and everything else, beside the one that is chosen.
  final Color before;
  final Color rest;

  final Color good;
  final Color goodBright;
  final Color goodFill;

  /// What went back, failed or was called off, and nothing else: a rose and never an alarm.
  final Color back;
  final Color backFill;
  final Color warningFill;

  /// What is lit: the button that leads, the chosen place of the bar.
  final LinearGradient lamp;
  final Color lampInk;
  final Color lampGlow;

  /// The one card of a screen that is a lamp itself, the same by day and by night.
  final LinearGradient lampCard;
  final Color lampCardInk;

  /// From nothing to the most, in six steps.
  final List<Color> heat;

  /// Kinds side by side in a chart, always in this order.
  final List<Color> chart;

  static const Alignment _lampFrom = Alignment(-.5, -.87);
  static const Alignment _lampTo = Alignment(.5, .87);

  static const LinearGradient _sandLamp = LinearGradient(
    begin: _lampFrom,
    end: _lampTo,
    colors: [Color(0xFFF8E8CC), Color(0xFFE3C294), Color(0xFFC9A77E)],
    stops: [0, .46, 1],
  );

  static const GardenColors _day = GardenColors._(
    ground: [Color(0xFFEFF3E9), Color(0xFFE4ECE2), Color(0xFFD9E6DB)],
    lightAbove: Color(0xE6FCE4BA),
    lightBelow: Color(0xB8AACFB9),
    pane: [Color(0xF0FFFFFF), Color(0xD1F9FCF7), Color(0xC7F2F8F1)],
    paneOver: Color(0xFFFDFEFC),
    edgeLit: Color(0xFFFFFFFF),
    edge: Color(0xE6FFFFFF),
    line: Color(0x1C063522),
    strongLine: Color(0x38063522),
    fill: Color(0x0E063522),
    strongFill: Color(0x1A063522),
    shade: Color(0x6B124630),
    secondInk: Color(0xFF2C4A3E),
    sand: Color(0xFFA8702F),
    sandBright: Color(0xFF8F5D20),
    sandText: Color(0xFF764506),
    before: Color(0xFFA28453),
    rest: Color(0xFF6F8B7A),
    good: Color(0xFF0F7A5A),
    goodBright: Color(0xFF0A5C43),
    goodFill: Color(0xFFD9ECDF),
    back: Color(0xFFB03F5C),
    backFill: Color(0xFFF5E0E4),
    warningFill: Color(0xFFF7E6CB),
    lamp: LinearGradient(
      begin: _lampFrom,
      end: _lampTo,
      colors: [Color(0xFF11704E), Color(0xFF08553A), Color(0xFF053522)],
      stops: [0, .48, 1],
    ),
    lampInk: Color(0xFFF7F4EA),
    lampGlow: Color(0x57086245),
    lampCard: _sandLamp,
    lampCardInk: Color(0xFF0A2A1E),
    heat: [
      Color(0x0D063522), Color(0xFFD3E6DA), Color(0xFFA5CDB8), //
      Color(0xFF5FA98A), Color(0xFF1F7D5C), Color(0xFF074A32),
    ],
    chart: [
      Color(0xFF0F7A5A), Color(0xFFBD8436), Color(0xFFB8506A), //
      Color(0xFF2F7DB0), Color(0xFF6E7F1F), Color(0xFF7F5FB0),
    ],
  );

  static const GardenColors _night = GardenColors._(
    ground: [Color(0xFF051911), Color(0xFF03110B), Color(0xFF061C14)],
    lightAbove: Color(0x24C9A77E),
    lightBelow: Color(0x381F7A55),
    pane: [Color(0x5C225842), Color(0x750E3123), Color(0x8F092419)],
    paneOver: Color(0xFF0C2B1F),
    edgeLit: Color(0xB3FAE2BA),
    edge: Color(0x2BC8E2D2),
    line: Color(0x1FC7DDCF),
    strongLine: Color(0x3DC7DDCF),
    fill: Color(0x12C7E2D2),
    strongFill: Color(0x24C7E2D2),
    shade: Color(0xD9000000),
    secondInk: Color(0xFFCBD8CD),
    sand: Color(0xFFDFBD8D),
    sandBright: Color(0xFFF7E6C9),
    sandText: Color(0xFFECD0A6),
    before: Color(0xFF9A8058),
    rest: Color(0xFF5F8572),
    good: Color(0xFF3CC796),
    goodBright: Color(0xFF9AF0CC),
    goodFill: Color(0xFF11422F),
    back: Color(0xFFEE9AAB),
    backFill: Color(0xFF43262D),
    warningFill: Color(0xFF3B3A21),
    lamp: _sandLamp,
    lampInk: Color(0xFF0A2A1E),
    lampGlow: Color(0x57E3C294),
    lampCard: _sandLamp,
    lampCardInk: Color(0xFF0A2A1E),
    heat: [
      Color(0x0EC7E2D2), Color(0xFF14432F), Color(0xFF1A6146), //
      Color(0xFF249270), Color(0xFF4FD0A0), Color(0xFFB5F7DC),
    ],
    chart: [
      Color(0xFF2AA981), Color(0xFFC98A35), Color(0xFFB94F74), //
      Color(0xFF4D9BD3), Color(0xFF859A2E), Color(0xFF9C7FD6),
    ],
  );

  /// A merchant's own page with the same fall of light the garden has.
  static List<Color> _groundOf(Color background) => [
        Color.lerp(
            background, Colors.white, isDarkColor(background) ? .03 : .3)!,
        background,
        Color.lerp(
            background, Colors.black, isDarkColor(background) ? .16 : .035)!,
      ];

  static LinearGradient _lampOf(Color colour, {required double share}) =>
      LinearGradient(
        begin: _lampFrom,
        end: _lampTo,
        colors: [
          Color.lerp(colour, Colors.white, share)!,
          Color.lerp(colour, Colors.white, share * .4)!,
          colour,
        ],
        stops: const [0, .48, 1],
      );

  GardenColors _with({
    List<Color>? ground,
    Color? lightAbove,
    Color? lightBelow,
    List<Color>? pane,
    Color? paneOver,
    Color? sand,
    Color? sandBright,
    Color? sandText,
    LinearGradient? lamp,
    Color? lampInk,
    Color? lampGlow,
    LinearGradient? lampCard,
    Color? lampCardInk,
  }) =>
      GardenColors._(
        ground: ground ?? this.ground,
        lightAbove: lightAbove ?? this.lightAbove,
        lightBelow: lightBelow ?? this.lightBelow,
        pane: pane ?? this.pane,
        paneOver: paneOver ?? this.paneOver,
        edgeLit: edgeLit,
        edge: edge,
        line: line,
        strongLine: strongLine,
        fill: fill,
        strongFill: strongFill,
        shade: shade,
        secondInk: secondInk,
        sand: sand ?? this.sand,
        sandBright: sandBright ?? this.sandBright,
        sandText: sandText ?? this.sandText,
        before: before,
        rest: rest,
        good: good,
        goodBright: goodBright,
        goodFill: goodFill,
        back: back,
        backFill: backFill,
        warningFill: warningFill,
        lamp: lamp ?? this.lamp,
        lampInk: lampInk ?? this.lampInk,
        lampGlow: lampGlow ?? this.lampGlow,
        lampCard: lampCard ?? this.lampCard,
        lampCardInk: lampCardInk ?? this.lampCardInk,
        heat: heat,
        chart: chart,
      );
}

/// A merchant's colour brought towards the ink until it can be read on [on].
class _Readable {
  const _Readable(this.colour, {required this.on, required this.ink});

  final Color colour;
  final Color on;
  final Color ink;

  Color get asMark => _reaching(3);
  Color get asText => _reaching(4.5);

  Color _reaching(double contrast) => [
        for (double share = 0; share < 1; share += .1)
          Color.lerp(colour, ink, share)!,
      ].firstWhere((candidate) => contrastOf(candidate, on) >= contrast,
          orElse: () => ink);
}
